"""Authored syscall transcripts protect the trace acceptance boundary."""

from pathlib import Path, PurePosixPath, PureWindowsPath
import unittest
import tempfile
import ntpath
import os
import json
import ctypes
import io
import hashlib
import sys
import socket
import subprocess
from unittest import mock
from types import SimpleNamespace

import observe_operations

from observe_operations import parse_strace, OperationObserver
from windows_operations import parse_events, decode_xml, normalize_paths
from windows_operations import KernelSession, timestamp_ticks


class StraceTest(unittest.TestCase):
    def test_calibration_child_reads_a_real_directory_descriptor_outside_its_cwd(self):
        if os.name == 'nt':
            self.skipTest('actual dir_fd control requires POSIX; decoder controls remain cross-host')
        with tempfile.TemporaryDirectory() as temporary, socket.socket() as server:
            root = Path(temporary).resolve()
            (root / 'alternate').mkdir()
            (root / 'alternate/via-descriptor').write_text('known descriptor bytes')
            (root / 'readable').write_text('known bytes')
            (root / 'denied').write_text('known denied bytes')
            server.bind(('127.0.0.1', 0))
            server.listen(1)
            # Execute the Linux calibration branch on this POSIX host; this
            # proves the actor, not strace delivery on a different OS.
            program = "import sys;sys.platform='linux';" + observe_operations.calibration_program()
            result = subprocess.run([sys.executable, '-c', program, str(root / 'readable'),
                str(root / 'missing'), str(root / 'denied'), str(server.getsockname()[1]),
                str(root / 'alternate')], cwd=root, capture_output=True, text=True, check=True)
            self.assertEqual(json.loads(result.stdout).get('descriptor'), 'known descriptor bytes')

    def test_symlink_read_checks_the_observed_endpoint_and_requested_route(self):
        if os.name == 'nt':
            self.skipTest('actual symlink read requires POSIX; endpoint decoder controls remain cross-host')
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary).resolve()
            (root / 'blocked').mkdir()
            (root / 'allowed').mkdir()
            secret = root / 'blocked/secret'
            secret.write_bytes(b'known secret')
            alias = root / 'allowed/alias'
            alias.symlink_to(secret)
            self.assertEqual(alias.read_bytes(), b'known secret')
            observer = OperationObserver(root / 'evidence', [root / 'blocked'])
            # The return annotation is the kernel endpoint recorded at open;
            # neither the decoder nor guard may resolve today's symlink.
            def capture(command, cwd, environment):
                observer.receipts.append({'observation': parse_strace(trace, cwd)})
                return subprocess.CompletedProcess(command, 0, '', '')
            alias.unlink()
            alias.write_bytes(b'changed after captured open')
            with mock.patch.object(observer, 'capture', capture):
                for requested, endpoint in ((alias, secret), (secret, alias)):
                    trace = (f'100 openat(AT_FDCWD, "{requested}", O_RDONLY) = 3<{endpoint}>\n'
                             '100 +++ exited with 0 +++\n')
                    with self.subTest(requested=requested), self.assertRaisesRegex(ValueError, 'blocked'):
                        observer.run([sys.executable], root, {})
                trace = (f'100 openat(AT_FDCWD, "{alias}", O_RDONLY) = 3<{alias}>\n'
                         '100 +++ exited with 0 +++\n')
                self.assertEqual(observer.run([sys.executable], root, {}).returncode, 0)
                trace = (f'100 openat(AT_FDCWD, "{secret}", O_RDONLY) = -1 EACCES (Permission denied)\n'
                         '100 +++ exited with 0 +++\n')
                with self.assertRaisesRegex(ValueError, 'blocked'):
                    observer.run([sys.executable], root, {})

    def test_successful_open_requires_a_known_absolute_endpoint(self):
        for result in ('3', '3<relative>', '3</blocked/secret', '3</blocked/secret (deleted)>'):
            with self.subTest(result=result), self.assertRaisesRegex(ValueError, 'endpoint'):
                parse_strace('100 openat(AT_FDCWD, "/allowed/alias", O_RDONLY) = ' + result +
                             '\n100 +++ exited with 0 +++\n', PurePosixPath('/prepared'))

    def test_unresolved_dirfd_is_incomplete_on_every_decoder_host(self):
        with self.assertRaisesRegex(ValueError, 'descriptor'):
            parse_strace('100 openat(3, "blocked/secret", O_RDONLY) = 4\n'
                         '100 +++ exited with 0 +++\n', PurePosixPath('/prepared'))

    def test_numeric_dirfd_without_observed_base_cannot_admit_a_read(self):
        if os.name == 'nt':
            self.skipTest('actual dir_fd control requires POSIX; transcript normalization remains cross-host')
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary).resolve()
            (root / 'blocked').mkdir()
            (root / 'prepared').mkdir()
            (root / 'blocked/secret').write_bytes(b'known secret')
            directory = os.open(root, os.O_RDONLY)
            try:
                with os.fdopen(os.open('blocked/secret', os.O_RDONLY, dir_fd=directory), 'rb') as actual:
                    self.assertEqual(actual.read(), b'known secret')
                trace = '100 openat(' + str(directory) + ', "blocked/secret", O_RDONLY) = 3\n100 +++ exited with 0 +++\n'
                observer = OperationObserver(root / 'evidence', [root / 'blocked'])
                def capture(command, cwd, environment):
                    observer.receipts.append({'observation': parse_strace(trace, cwd)})
                    return subprocess.CompletedProcess(command, 0, '', '')
                with mock.patch.object(observer, 'capture', capture):
                    with self.assertRaisesRegex(ValueError, 'descriptor'):
                        observer.run([sys.executable], root / 'prepared', {})
            finally:
                os.close(directory)

    def test_decoded_dirfd_and_cwd_paths_use_their_observed_absolute_bases(self):
        trace = ('100 openat(3<\\x2f\\x62\\x6c\\x6f\\x63\\x6b\\x65\\x64>, "secret", O_RDONLY) = 4<\\x2f\\x62\\x6c\\x6f\\x63\\x6b\\x65\\x64\\x2f\\x73\\x65\\x63\\x72\\x65\\x74>\n'
                 '100 openat(AT_FDCWD</actual>, "allowed", O_RDONLY) = 5</actual/allowed>\n'
                 '100 +++ exited with 0 +++\n')
        paths = [event['path'] for event in parse_strace(trace, PurePosixPath('/prepared'))['events']]
        self.assertEqual(paths, ['/blocked/secret', '/actual/allowed'])
        self.assertEqual([event['resolved_path'] for event in parse_strace(trace, PurePosixPath('/prepared'))['events']],
                         ['/blocked/secret', '/actual/allowed'])

    def test_child_file_and_network_operations_survive_normalization(self):
        trace = '\n'.join([
            '100 execve("/bin/app", ["/bin/app"], 0x123) = 0',
            '100 clone(child_stack=NULL, flags=SIGCHLD) = 101',
            '101 openat(AT_FDCWD, "missing", O_RDONLY) = -1 ENOENT (No such file or directory)',
            '101 socket(AF_INET, SOCK_STREAM, IPPROTO_TCP) = 3',
            '101 connect(3, {sa_family=AF_INET, sin_port=htons(4040), sin_addr=inet_addr("127.0.0.1")}, 16) = 0',
            '101 +++ exited with 0 +++',
            '100 +++ exited with 0 +++',
        ])
        value = parse_strace(trace, PurePosixPath('/prepared'))
        self.assertTrue(value['complete'])
        self.assertTrue(any(e['pid'] == 101 and e.get('path') == '/prepared/missing'
                            and 'ENOENT' in e['result'] for e in value['events']))
        self.assertTrue(any(e['operation'] == 'connect' for e in value['events']))
        self.assertTrue(any(e['operation'] == 'execve' and e['path'] == '/bin/app'
                            for e in value['events']))

    def test_missing_exit_is_incomplete_even_with_successful_exec(self):
        with self.assertRaisesRegex(ValueError, 'terminal'):
            parse_strace('100 execve("/bin/app", [], 0x123) = 0\n', PurePosixPath('/prepared'))

    def test_unknown_terminal_marker_cannot_claim_process_exit(self):
        with self.assertRaisesRegex(ValueError, 'terminal'):
            parse_strace('100 execve("/bin/app", [], 0x123) = 0\n'
                         '100 +++ unknown lifecycle record +++\n', PurePosixPath('/prepared'))

    def test_truncated_path_cannot_prove_absence(self):
        with self.assertRaisesRegex(ValueError, 'truncated'):
            parse_strace('100 openat(AT_FDCWD, "/hidden/long"..., O_RDONLY) = 3\n'
                         '100 +++ exited with 0 +++\n', PurePosixPath('/prepared'))

    def test_late_clone_return_preserves_child_chdir(self):
        trace = '\n'.join([
            '100 clone(flags=SIGCHLD <unfinished ...>',
            '101 chdir("/outside") = 0',
            '100 <... clone resumed>) = 101',
            '101 openat(AT_FDCWD, "secret", O_RDONLY) = -1 EACCES (Permission denied)',
            '101 +++ exited with 0 +++',
            '100 +++ exited with 0 +++',
        ])
        value = parse_strace(trace, PurePosixPath('/prepared'))
        self.assertTrue(any(e.get('path') == '/outside/secret' for e in value['events']))

    def test_child_inherits_parent_cwd_before_clone_return(self):
        trace = '\n'.join([
            '100 chdir("/alternate") = 0',
            '100 clone(flags=SIGCHLD <unfinished ...>',
            '101 openat(AT_FDCWD, "blocked/secret", O_RDONLY) = 3</alternate/blocked/secret>',
            '100 <... clone resumed>) = 101',
            '101 +++ exited with 0 +++',
            '100 +++ exited with 0 +++',
        ])
        value = parse_strace(trace, PurePosixPath('/prepared'))
        self.assertTrue(any(e.get('path') == '/alternate/blocked/secret' for e in value['events']))

    def test_confirmed_child_requires_its_own_terminal_record(self):
        with self.assertRaisesRegex(ValueError, 'terminal'):
            parse_strace('100 clone(flags=SIGCHLD) = 101\n100 +++ exited with 0 +++\n', PurePosixPath('/prepared'))

    def test_linux_paths_keep_posix_meaning_under_windows_host_primitives(self):
        trace = '\n'.join([
            '100 openat(AT_FDCWD, "missing", O_RDONLY) = -1 ENOENT (missing)',
            '100 chdir("/alternate") = 0',
            '100 clone(flags=SIGCHLD) = 101',
            '101 openat(AT_FDCWD, "blocked/secret", O_RDONLY) = 3</alternate/blocked/secret>',
            '101 chdir("/outside") = 0',
            '101 openat(AT_FDCWD, "secret", O_RDONLY) = 3</outside/secret>',
            '101 +++ exited with 0 +++',
            '100 +++ exited with 0 +++',
        ])
        with mock.patch.object(observe_operations, 'Path', PureWindowsPath), \
                mock.patch.object(observe_operations.os, 'path', ntpath):
            value = parse_strace(trace, PurePosixPath('/prepared'))
        paths = {event.get('path') for event in value['events']}
        self.assertTrue({'/prepared/missing', '/alternate/blocked/secret', '/outside/secret'} <= paths)
        self.assertEqual({event['resolved_path'] for event in value['events'] if 'resolved_path' in event},
                         {'/alternate/blocked/secret', '/outside/secret'})


class ExecutableIdentityTest(unittest.TestCase):
    def check_alias(self, unrelated, console=None):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary).resolve()
            (root / 'segment').mkdir()
            executable = root / 'python.exe'
            executable.write_bytes(b'trusted executable fixture')
            extra = root / 'unrelated.exe'
            extra.write_bytes(b'untrusted executable fixture')
            alias = root / 'segment/../python.exe'
            observer = OperationObserver(root / 'observations')
            # The capture input contains the exact launched spelling, like
            # execve; it supplies neither canonicalization nor trust decisions.
            def capture(command, directory, environment):
                events = [{'pid': 1, 'operation': 'execve', 'path': str(command[0])},
                          {'pid': 1, 'operation': 'image_10', 'path': str(command[0])}]
                if unrelated and console is None:
                    events.append({'pid': 1, 'operation': 'execve', 'path': str(extra)})
                if console is not None:
                    events.append({'pid': 2, 'operation': 'image_10', 'path': console})
                events.append({'pid': 1, 'operation': 'connect', 'network': True})
                observer.receipts.append({'observation': {'pids': [1, 2] if console else [1], 'events': events}})
                return subprocess.CompletedProcess(command, 0, '', '')
            with mock.patch.object(observer, 'capture', capture):
                with self.assertRaisesRegex(ValueError, 'untrusted executable' if unrelated else 'network') as error:
                    observer.run([str(alias)], root, {})
                if unrelated:
                    self.assertTrue(str(error.exception).endswith(observe_operations.os.path.normcase(console or str(extra))))

    def test_trusted_root_alias_reaches_network_guard(self):
        self.check_alias(False)

    def test_unrelated_executable_still_fails_before_network(self):
        self.check_alias(True)

    def test_unrelated_executable_refusal_uses_windows_path_spelling(self):
        with mock.patch.object(observe_operations.os.path, 'normcase', ntpath.normcase):
            self.check_alias(True)

    def test_windows_console_host_uses_the_native_system_directory_and_refuses_project_decoys(self):
        def directory(buffer, length):
            buffer.value = r'C:\Windows\System32'
            return len(buffer.value)
        api = SimpleNamespace(GetSystemDirectoryW=mock.Mock(side_effect=directory))
        with mock.patch.object(observe_operations, 'os', SimpleNamespace(name='nt', path=ntpath, sep='\\')):
            with mock.patch.object(ctypes, 'WinDLL', return_value=api, create=True):
                self.check_alias(False, r'C:\Windows\System32\conhost.exe')
                self.check_alias(True, r'C:\project\conhost.exe')

    def test_unconfirmed_windows_system_directory_cannot_supply_a_trusted_console_host(self):
        for value, count in ((r'C:\Windows\System32', 0), (r'C:\Windows\System32', 32768), ('relative', 8)):
            def directory(buffer, length):
                buffer.value = value
                return count
            api = SimpleNamespace(GetSystemDirectoryW=mock.Mock(side_effect=directory))
            with tempfile.TemporaryDirectory() as temporary:
                observer = OperationObserver(Path(temporary) / 'observations')
                with mock.patch.object(observe_operations, 'os', SimpleNamespace(name='nt', path=ntpath, sep='\\')):
                    with mock.patch.object(ctypes, 'WinDLL', return_value=api, create=True):
                        with self.subTest(value=value, count=count), self.assertRaisesRegex(ValueError, 'system directory'):
                            observer.allowed_executables([sys.executable])


class WindowsCaptureTest(unittest.TestCase):
    def test_interruption_after_root_wait_still_closes_its_descendant_before_trace_stop(self):
        class Session:
            def __init__(self, path): self.path = path
            def start(self): self.path.write_bytes(b'ETW transport fixture')
            def stop(self):
                stopped.append(descendant_alive())
                return [0, 0, 0]
        with tempfile.TemporaryDirectory() as temporary:
            ready = Path(temporary) / 'ready.json'
            descendant = ('import os,socket,json,time;from pathlib import Path;'
                's=socket.socket();s.bind(("127.0.0.1",0));s.listen();'
                'Path(' + repr(str(ready)) + ').write_text(json.dumps({"pid":os.getpid(),'
                '"port":s.getsockname()[1]}));time.sleep(60)')
            program = ('import subprocess,sys,time;from pathlib import Path;'
                'subprocess.Popen([sys.executable,"-c",' + repr(descendant) + ']);'
                'p=Path(' + repr(str(ready)) + ')\nwhile not p.exists(): time.sleep(.01)')
            native_popen, stopped, actors = subprocess.Popen, [], []
            def descendant_alive():
                if not ready.exists(): return False
                value = json.loads(ready.read_text())
                try:
                    with socket.create_connection(('127.0.0.1', value['port']), timeout=1): return True
                except OSError: return False
            def launch(command, **kwargs):
                child = native_popen(command, **kwargs)
                if program in command:
                    actors.append(child)
                    native_wait = child.wait
                    first = True
                    def wait(timeout=None):
                        nonlocal first
                        result = native_wait(timeout=timeout)
                        if first:
                            first = False
                            raise KeyboardInterrupt()
                        return result
                    child.wait = wait
                return child
            with mock.patch.object(observe_operations.sys, 'platform', 'win32'), \
                    mock.patch('windows_operations.KernelSession', Session), \
                    mock.patch.object(subprocess, 'Popen', launch):
                try:
                    observer = OperationObserver(Path(temporary) / 'evidence')
                    with self.assertRaises(KeyboardInterrupt):
                        observer.capture([sys.executable, '-c', program], temporary, dict(os.environ))
                    self.assertEqual(actors[0].returncode, 0)
                    self.assertEqual(stopped, [False])
                    self.assertFalse(descendant_alive())
                    self.assertEqual(observer.receipts, [])
                finally:
                    # The failing control's known child keeps this socket open
                    # for its entire lifetime; never signal a guessed process.
                    if descendant_alive():
                        os.kill(json.loads(ready.read_text())['pid'], 9)

    def test_interrupted_actor_is_reaped_before_capture_stops(self):
        actors, stops = [], []
        native_popen = subprocess.Popen
        native_exit_wait = observe_operations.wait_actor_exit
        interrupted = False
        def interrupt_wait(child, timeout):
            nonlocal interrupted
            if not interrupted:
                interrupted = True
                raise KeyboardInterrupt()
            return native_exit_wait(child, timeout)
        program = 'import time;time.sleep(60)'
        class Session:
            def __init__(self, path):
                self.path = path
            def start(self):
                self.path.write_bytes(b'ETW transport fixture')
            def stop(self):
                stops.append(actors[0].returncode)
                return [0, 0, 0]
        def launch(command, **kwargs):
            child = native_popen(command, **kwargs)
            if program in command:
                actors.append(child)
                native_wait = child.wait
                child.native_wait = native_wait
                first = True
                def wait(timeout=None):
                    nonlocal first
                    if first:
                        first = False
                        raise KeyboardInterrupt()
                    return native_wait(timeout=timeout)
                if os.name == 'nt':
                    child.wait = wait
            return child
        with tempfile.TemporaryDirectory() as temporary, \
                mock.patch.object(observe_operations.sys, 'platform', 'win32'), \
                mock.patch('windows_operations.KernelSession', Session), \
                mock.patch.object(observe_operations, 'wait_actor_exit', side_effect=interrupt_wait), \
                mock.patch.object(subprocess, 'Popen', launch):
            observer = OperationObserver(Path(temporary) / 'evidence')
            try:
                with self.assertRaises(KeyboardInterrupt):
                    observer.capture([sys.executable, '-c', program], temporary, dict(os.environ))
                with self.subTest(actor=True):
                    self.assertIsNotNone(actors[0].returncode)
                with self.subTest(trace_order=True):
                    self.assertTrue(stops and stops[0] is not None)
                self.assertEqual(observer.receipts, [])
            finally:
                for child in actors:
                    if child.poll() is None:
                        child.kill()
                    child.native_wait(timeout=30)

    def test_owned_stream_preparation_preserves_strict_utf8_output(self):
        # ETW is a transport fixture here. Actual children/files prove stream
        # preparation; Windows calibration alone proves named kernel delivery.
        # Exact non-ASCII bytes around the Windows public HTML export failure.
        payload = b'PUBLIC LICENSE (\xe2\x80\x9cAGREEMENT\xe2\x80\x9d)'
        expected = 'PUBLIC LICENSE (“AGREEMENT”)'
        native_open = io.open
        def legacy_text_open(path, mode='r', buffering=-1, encoding=None, errors=None,
                             newline=None, closefd=True, opener=None):
            # Emulate the Windows cp1252 text default while retaining real I/O.
            if 'b' not in mode and encoding in (None, 'locale'):
                encoding = 'cp1252'
            return native_open(path, mode, buffering, encoding, errors, newline, closefd, opener)
        class Session:
            def __init__(self, path):
                self.path = path
            def start(self):
                self.path.write_bytes(b'ETW transport fixture')
            def stop(self):
                return [0, 0, 0]
        launched, native_popen = [], subprocess.Popen
        def launch(*args, **kwargs):
            child = native_popen(*args, **kwargs)
            launched.append(child)
            return child
        def convert(command, **kwargs):
            path = Path(command[command.index('-o') + 1])
            pid = str(launched[-1].pid)
            xml = '<Events>'
            for opcode in (1, 2):
                xml += ('<Event><System><Provider Guid="{3d6fa8d0-fe05-11d0-9dda-00c04fd7ba7c}"/>'
                        '<Opcode>' + str(opcode) + '</Opcode><TimeCreated SystemTime="1970-01-01T00:00:0' +
                        str(opcode) + 'Z"/></System><EventData><Data Name="ProcessId">' + pid +
                        '</Data><Data Name="ParentId">1</Data></EventData></Event>')
            path.write_text(xml + '</Events>')
            return subprocess.CompletedProcess(command, 0, '', '')
        for case, stdout, stderr in (('unicode', payload, payload),
                                     ('invalid-stdout', b'\xff', b'plain'),
                                     ('invalid-stderr', b'plain', b'\xff')):
            launched.clear()
            with self.subTest(case=case), tempfile.TemporaryDirectory() as temporary, \
                    mock.patch.object(observe_operations.sys, 'platform', 'win32'), \
                    mock.patch.dict(os.environ, {'SystemRoot': temporary}), \
                    mock.patch('windows_operations.KernelSession', Session), \
                    mock.patch('windows_operations.device_paths', return_value={}), \
                    mock.patch.object(subprocess, 'Popen', launch), \
                    mock.patch.object(subprocess, 'run', convert), \
                    mock.patch.object(io, 'open', legacy_text_open):
                observer = OperationObserver(Path(temporary) / 'operations', [temporary])
                program = ('import os,sys;'
                           'assert os.fstat(1).st_size==0 and os.fstat(2).st_size==0;'
                           'sys.stdout.buffer.write(' + repr(stdout) + ');'
                           'sys.stderr.buffer.write(' + repr(stderr) + ')')
                if case != 'unicode':
                    with self.assertRaises(UnicodeDecodeError):
                        observer.capture([sys.executable, '-c', program], temporary, dict(os.environ))
                    self.assertEqual(observer.receipts, [])
                    continue
                result = observer.capture([sys.executable, '-c', program], temporary, dict(os.environ))
                self.assertEqual((result.returncode, result.stdout, result.stderr), (0, expected, expected))
                self.assertEqual(len(launched), 2)
                self.assertEqual(observer.receipts[-1]['observation'].get('preparation'),
                                 {'role': 'capture-stream-names', 'pid': launched[0].pid, 'exit_code': 0})
                for path in launched[0].args[-2:]:
                    self.assertFalse(Path(path).is_relative_to(Path(temporary)))


class WindowsTraceTest(unittest.TestCase):
    def shared_object_records(self):
        # Exact Create/Query/Cleanup/Close and actor lifetimes from retained capture1.
        records = [dict(family='process', opcode=opcode, time=point,
                        data={'ProcessId': str(pid), 'ParentId': str(parent)})
            for opcode, point, pid, parent in (
                (1, 17984169220793621, 8396, 8132), (2, 17984169222796271, 8396, 8132),
                (1, 17984169221260727, 2932, 8396), (2, 17984169221466543, 2932, 8396),
                (1, 17984169221290529, 2636, 2932), (2, 17984169221475061, 2636, 2932))]
        records += [dict(family='thread', opcode=opcode, time=point,
                         data={'ProcessId': str(pid), 'TThreadId': str(tid)})
            for opcode, point, pid, tid in (
                (1, 17984169221262228, 2932, 5400), (2, 17984169221461835, 2932, 5400),
                (1, 17984169221351736, 2636, 5496), (2, 17984169221472386, 2636, 5496))]
        for opcode, point, end, tid, irp in (
                (64, 17984169221287094, 17984169221287239, 5400, '0xFFFFB4836DDAE0F8'),
                (74, 17984169221287915, 17984169221287927, 5400, '0xFFFFB4836DDAE0F8'),
                (65, 17984169221291896, 17984169221291949, 5400, '0xFFFFB4836DDAE0F8'),
                (66, 17984169221484610, 17984169221484670, 5496, '0xFFFFB48366DB08A8')):
            data = {'FileObject': '0xFFFFB4837103D6A0', 'IrpPtr': irp, 'TTID': str(tid)}
            data.update({'OpenPath': r'\Device\HarddiskVolume3\Windows\System32\Conhost.exe'}
                        if opcode == 64 else {'FileKey': '0xFFFFC50289731A10'})
            records += [dict(family='file', opcode=opcode, time=point, data=data),
                        dict(family='file', opcode=76, time=end, data={'IrpPtr': irp, 'NtStatus': '0'})]
        return records

    def test_shared_object_release_is_metadata_not_an_input_access(self):
        value = parse_events(self.shared_object_records(), 8396, [0, 0, 0])
        self.assertEqual([(event['operation'], event['pid']) for event in value['events']],
                         [('file_64', 2932), ('file_74', 2932)])

    def test_actor_file_access_requires_its_thread_birth_process_generation(self):
        for closer in ('different-process', 'same-process', 'same-thread'):
            records = self.shared_object_records()
            next(v for v in records if v['family'] == 'process' and v['opcode'] == 2 and
                 v['data']['ProcessId'] == '2932')['time'] = 17984169221265000
            for opcode, point in ((1, 17984169221270000), (2, 17984169221466543)):
                records.append(dict(family='process', opcode=opcode, time=point,
                                    data={'ProcessId': '2932', 'ParentId': '8396'}))
            if closer == 'same-process':
                for event in records:
                    if event['family'] == 'thread' and event['data']['TThreadId'] == '5496':
                        event['data']['ProcessId'] = '2932'
            elif closer == 'same-thread':
                next(event for event in records if event['family'] == 'file' and
                     event['opcode'] == 66)['data']['TTID'] = '5400'
            with self.subTest(closer=closer), self.assertRaisesRegex(ValueError, 'generation'):
                parse_events(records, 8396, [0, 0, 0])

    def cross_thread_records(self):
        # Actual predecessor capture identities/times, run52186459477.
        path = (r'\Device\HarddiskVolume3\Users\runneradmin\AppData\Local\Temp'
                r'\archway-archive-lifecycle-bf9iqg5f\project' + '\\')
        return [
            dict(family='process', opcode=1, time=17984136834167752,
                 data={'ProcessId': '9212', 'ParentId': '9816'}),
            dict(family='thread', opcode=1, time=17984136834169820,
                 data={'ProcessId': '9212', 'TThreadId': '2092'}),
            dict(family='file', opcode=64, time=17984136834313782,
                 data={'FileObject': '0xFFFF8D07016B7160', 'OpenPath': path,
                       'IrpPtr': '0xFFFF8D06FE4F5A08', 'TTID': '2092'}),
            dict(family='file', opcode=76, time=17984136834314149,
                 data={'IrpPtr': '0xFFFF8D06FE4F5A08', 'NtStatus': '0'}),
            dict(family='thread', opcode=1, time=17984136834601282,
                 data={'ProcessId': '9212', 'TThreadId': '4180'}),
            dict(family='thread', opcode=2, time=17984136834633062,
                 data={'ProcessId': '9212', 'TThreadId': '2092'}),
            dict(family='thread', opcode=2, time=17984136834644030,
                 data={'ProcessId': '9212', 'TThreadId': '4180'}),
            dict(family='process', opcode=2, time=17984136834649688, data={'ProcessId': '9212'}),
        ]

    def test_actual_release_after_thread_and_process_end_does_not_revive_access(self):
        for opcode, point, end in ((65, 17984136834651155, 17984136834651280),
                                   (66, 17984136834651341, 17984136834651400)):
            records = self.cross_thread_records()
            records += [dict(family='file', opcode=opcode, time=point,
                data={'FileObject': '0xFFFF8D07016B7160', 'FileKey': '0xFFFFE78707027810',
                      'IrpPtr': '0xFFFF8D06FDCED608', 'TTID': '4180'}),
                dict(family='file', opcode=76, time=end, data={'IrpPtr': '0xFFFF8D06FDCED608', 'NtStatus': '0'})]
            with self.subTest(opcode=opcode):
                value = parse_events(records, 9212, [0, 0, 0])
                self.assertEqual([(event['operation'], event['pid']) for event in value['events']],
                                 [('file_64', 9212)])

    def test_actor_input_still_requires_a_path_and_its_own_completion(self):
        for invalid in ('missing-completion', 'unnamed-fresh-create'):
            records = self.cross_thread_records()
            if invalid == 'missing-completion':
                del records[3]
            else:
                records += [dict(family='file', opcode=64, time=17984136834350000,
                    data={'FileObject': '0xFFFF8D07016B7160', 'OpenPath': '',
                          'IrpPtr': '0x222', 'TTID': '2092'}),
                    dict(family='file', opcode=76, time=17984136834350001,
                         data={'IrpPtr': '0x222', 'NtStatus': '0'})]
            with self.subTest(invalid=invalid), self.assertRaisesRegex(ValueError, 'path|terminal'):
                parse_events(records, 9212, [0, 0, 0])

    def create_key_records(self):
        # Exact named-open/key/unknown-object chain from capture1, run52181230498.
        path = r'\Device\HarddiskVolume3\hostedtoolcache\windows\Python\3.12.10\x64\python.exe'
        return [
            dict(family='process', opcode=3, time=17984105135833011,
                 data={'ProcessId': '1784', 'ParentId': '6720'}),
            dict(family='thread', opcode=3, time=17984105135833013,
                 data={'ProcessId': '1784', 'TThreadId': '8720'}),
            dict(family='file', opcode=64, time=17984105136041010,
                 data={'FileObject': '0xFFFF938C7DDB3D60', 'OpenPath': path,
                       'IrpPtr': '0xFFFF938C770B25C8', 'TTID': '8720'}),
            dict(family='file', opcode=76, time=17984105136041128,
                 data={'IrpPtr': '0xFFFF938C770B25C8', 'NtStatus': '0'}),
            dict(family='file', opcode=74, time=17984105136041158,
                 data={'FileObject': '0xFFFF938C7DDB3D60', 'FileKey': '0xFFFFAE0EB63F0710',
                       'IrpPtr': '0xFFFF938C770B25C8', 'TTID': '8720'}),
            dict(family='file', opcode=76, time=17984105136041168,
                 data={'IrpPtr': '0xFFFF938C770B25C8', 'NtStatus': '0'}),
            dict(family='file', opcode=66, time=17984105136041243,
                 data={'FileObject': '0xFFFF938C7DDB3D60', 'FileKey': '0xFFFFAE0EB63F0710', 'TTID': '8720'}),
            dict(family='process', opcode=1, time=17984105136044812,
                 data={'ProcessId': '5352', 'ParentId': '1784'}),
            dict(family='thread', opcode=1, time=17984105136045982,
                 data={'ProcessId': '5352', 'TThreadId': '9008'}),
            dict(family='file', opcode=74, time=17984105136175864,
                 data={'FileObject': '0xFFFF938C7DB8D0A0', 'FileKey': '0xFFFFAE0EB63F0710',
                       'IrpPtr': '0xFFFF938C770B2A98', 'TTID': '9008'}),
            dict(family='file', opcode=76, time=17984105136175884,
                 data={'IrpPtr': '0xFFFF938C770B2A98', 'NtStatus': '0'}),
            dict(family='thread', opcode=2, time=17984105136436063,
                 data={'ProcessId': '5352', 'TThreadId': '9008'}),
            dict(family='process', opcode=2, time=17984105136438462, data={'ProcessId': '5352'}),
        ]

    def test_actual_completed_create_can_name_a_key_without_name_create(self):
        value = parse_events(self.create_key_records(), 5352, [0, 0, 0])
        self.assertEqual(value['events'], [{'pid': 5352, 'operation': 'file_74', 'result': '0x0',
            'path': r'\Device\HarddiskVolume3\hostedtoolcache\windows\Python\3.12.10\x64\python.exe'}])

    def test_explicit_key_name_remains_authoritative_over_an_open_path_alias(self):
        records = self.create_key_records()
        # This 8.3/long-name contrast occurs for one stdout key in capture0.
        records[2]['data']['OpenPath'] = r'\Device\HarddiskVolume3\Users\RUNNER~1\AppData\Local\Temp\stdout'
        name = r'\Device\HarddiskVolume3\Users\runneradmin\AppData\Local\Temp\stdout'
        records.append(dict(family='file', opcode=32, time=17984105136042000,
                            data={'FileKey': '0xFFFFAE0EB63F0710', 'FileName': name}))
        value = parse_events(records, 5352, [0, 0, 0])
        self.assertEqual(value['events'][0]['path'], name)

    def test_create_key_witness_requires_success_same_open_generation_and_unique_path(self):
        for invalid in ('missing-create', 'missing-completion', 'failed-create', 'pending-create',
                        'closed', 'deleted', 'conflict'):
            records = self.create_key_records()
            if invalid == 'missing-create':
                del records[2]
            elif invalid == 'missing-completion':
                del records[3]
            elif invalid == 'failed-create':
                records[3]['data']['NtStatus'] = '0xc0000022'
            elif invalid == 'pending-create':
                records[3]['data']['NtStatus'] = '0x103'
            elif invalid == 'closed':
                records.append(dict(family='file', opcode=66, time=17984105136041140,
                                    data={'FileObject': '0xFFFF938C7DDB3D60', 'TTID': '8720'}))
            elif invalid == 'deleted':
                records.append(dict(family='file', opcode=35, time=17984105136041140,
                                    data={'FileKey': '0xFFFFAE0EB63F0710'}))
            else:
                records += [dict(family='file', opcode=64, time=17984105136042000,
                    data={'FileObject': '0x123', 'OpenPath': r'C:\blocked\different', 'IrpPtr': '0x321', 'TTID': '8720'}),
                    dict(family='file', opcode=76, time=17984105136042001, data={'IrpPtr': '0x321', 'NtStatus': '0'}),
                    dict(family='file', opcode=74, time=17984105136042002,
                         data={'FileObject': '0x123', 'FileKey': '0xFFFFAE0EB63F0710', 'IrpPtr': '0x321', 'TTID': '8720'}),
                    dict(family='file', opcode=76, time=17984105136042003, data={'IrpPtr': '0x321', 'NtStatus': '0'})]
            with self.subTest(invalid=invalid), self.assertRaisesRegex(ValueError, 'unresolved'):
                parse_events(records, 5352, [0, 0, 0])

    def test_release_metadata_never_claims_an_actor_access_at_any_lifetime_boundary(self):
        for opcode in (65, 66):
            for point in (0, 1, 2, 12):
                records = self.records() + [dict(family='file', opcode=opcode, time=point,
                    data={'FileObject': '0xdead', 'TTID': '8180'})]
                with self.subTest(opcode=opcode, point=point):
                    value = parse_events(records, 100, [0, 0, 0])
                    self.assertEqual([event['operation'] for event in value['events']], ['file_64', 'tcp_10'])

    def test_actual_system_wrapper_header_is_metadata_not_an_operation(self):
        # Relevant header fields from run 52162822813. The operation is an
        # independent control, so accepting the header cannot imply absence.
        xml = '''<Events><Event><System>
<Provider Guid="{9e814aad-3204-11d2-9a82-006008a86939}"/><Opcode>0</Opcode><Version>2</Version>
<TimeCreated SystemTime="2026-12-27T19:54:07.124001100+00:00"/></System><EventData>
<Data Name="PointerSize">8</Data><Data Name="EventsLost">0</Data><Data Name="BuffersLost">0</Data>
</EventData><ExtendedTracingInfo><EventGuid>{68fdd900-4a3e-11d1-84f4-0000f80464e3}</EventGuid>
</ExtendedTracingInfo></Event><Event><System>
<Provider Guid="{9a280ac0-c8e0-11d1-84e2-00c04fb998a2}"/><Opcode>10</Opcode>
<TimeCreated SystemTime="1970-01-01T00:00:00Z"/></System><EventData><Data Name="PID">101</Data>
</EventData></Event></Events>'''
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / 'trace.xml'
            path.write_text(xml)
            self.assertEqual(decode_xml(path), [{'family': 'tcp', 'opcode': 10, 'time': 0,
                                                'data': {'PID': '101'}}])
            for changed in (xml.replace('<Opcode>0</Opcode>', '<Opcode>82</Opcode>', 1),
                            xml.replace('Name="EventsLost">0', 'Name="EventsLost">1')):
                path.write_text(changed)
                with self.assertRaises(ValueError):
                    decode_xml(path)

    def test_actual_tracerpt_utc_precision_keeps_100ns_identity(self):
        self.assertEqual(timestamp_ticks('1970-01-01T00:00:00.000000100+00:00'), 1)

    def test_actual_classic_thread_payload_uses_payload_process_and_thread(self):
        # Exact Thread v3 payload from run 52162822813, not its header PID.
        payload = ('040000009C270000000021EC08ABFFFF009020EC08ABFFFF0000000000000000'
                   '00000000000000000F0000000000000040DBCECF04F8FFFF0000000000000000'
                   '00000000080502000000')
        xml = ('<Events><Event><System><Provider Guid="{3d6fa8d1-fe05-11d0-9dda-00c04fd7ba7c}"/>'
               '<Opcode>1</Opcode><Version>3</Version><TimeCreated SystemTime="1970-01-01T00:00:00Z"/>'
               '<Execution ProcessID="999" ThreadID="9999"/></System><ProcessingErrorData>'
               '<ErrorCode>15005</ErrorCode><EventPayload>' + payload +
               '</EventPayload></ProcessingErrorData></Event></Events>')
        # Actual SetName v2 from the retained Dart-check capture; never Start/End.
        name_event = ('<Event><System><Provider Guid="{3d6fa8d1-fe05-11d0-9dda-00c04fd7ba7c}"/>'
            '<Opcode>72</Opcode><Version>2</Version><TimeCreated SystemTime="2026-12-28T00:15:22.135199000Z"/>'
            '</System><EventData><Data Name="ProcessId">0xA4C</Data><Data Name="ThreadId">0x1578</Data>'
            '<Data Name="ThreadName">Console Driver Message IO Thread</Data></EventData></Event>')
        xml = xml.replace('</Events>', name_event + '</Events>')
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / 'trace.xml'
            path.write_text(xml)
            records = decode_xml(path)
            self.assertEqual(len(records), 1)
            self.assertEqual(records[0]['data'], {'ProcessId': '4', 'TThreadId': '10140'})
            for changed in (xml.replace('<Version>2</Version>', '<Version>3</Version>'),
                            xml.replace('Name="ThreadName"', 'Name="Unknown"'),
                            xml.replace('>0xA4C</Data>', '>0x100000000</Data>'),
                            xml.replace('<Opcode>72</Opcode>', '<Opcode>99</Opcode>')):
                path.write_text(changed)
                with self.assertRaises(ValueError):
                    parse_events(self.records() + decode_xml(path), 100, [0, 0, 0])

    def test_literal_xml_decodes_payload_thread_and_utc_ticks(self):
        xml = r'''<Events xmlns="http://schemas.microsoft.com/win/2004/08/events/event"><Event>
<System><Provider Guid="{90cbdc39-4a3e-11d1-84f4-0000f80464e3}"/><Opcode>64</Opcode>
<TimeCreated SystemTime="1970-01-01T00:00:00.0000001Z"/><Execution ProcessID="999" ThreadID="9999"/></System>
<EventData><Data Name="TTID">1010</Data><Data Name="IrpPtr">0x123</Data>
<Data Name="OpenPath">C:\prepared\input</Data></EventData></Event></Events>'''
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / 'trace.xml'
            path.write_text(xml)
            self.assertEqual(decode_xml(path), [{'family': 'file', 'opcode': 64, 'time': 1,
                'data': {'TTID': '1010', 'IrpPtr': '0x123', 'OpenPath': r'C:\prepared\input'}}])

    def test_unmapped_case_variant_device_path_cannot_be_a_dos_path(self):
        with self.assertRaisesRegex(ValueError, 'unresolved'):
            normalize_paths({'events': [{'path': r'\device\unmapped\file'}]}, {})

    def test_known_local_pipe_is_ipc_not_an_unresolved_disk_path(self):
        value = normalize_paths({'events': [{'path': r'\Device\NamedPipe\archway'}]}, {})
        self.assertEqual(value['events'], [{'path': r'\device\namedpipe\archway', 'ipc': True}])

    def records(self):
        return [
            {'family': 'process', 'opcode': 1, 'time': 1, 'data': {'ProcessId': '100', 'ParentId': '10'}},
            {'family': 'thread', 'opcode': 1, 'time': 2, 'data': {'ProcessId': '100', 'TThreadId': '1000'}},
            {'family': 'process', 'opcode': 1, 'time': 3, 'data': {'ProcessId': '101', 'ParentId': '100'}},
            {'family': 'thread', 'opcode': 1, 'time': 4, 'data': {'ProcessId': '101', 'TThreadId': '1010'}},
            {'family': 'file', 'opcode': 64, 'time': 5, 'header_pid': 999,
             'data': {'TTID': '1010', 'IrpPtr': '0x123', 'FileObject': '0x456', 'OpenPath': 'C:\\prepared\\missing'}},
            {'family': 'file', 'opcode': 76, 'time': 6, 'header_pid': 999,
             'data': {'IrpPtr': '0x123', 'NtStatus': '0xc0000034'}},
            {'family': 'tcp', 'opcode': 10, 'time': 7, 'header_pid': 999, 'data': {'PID': '101'}},
            {'family': 'thread', 'opcode': 2, 'time': 8, 'data': {'ProcessId': '101', 'TThreadId': '1010'}},
            {'family': 'process', 'opcode': 2, 'time': 9, 'data': {'ProcessId': '101'}},
            {'family': 'thread', 'opcode': 2, 'time': 10, 'data': {'ProcessId': '100', 'TThreadId': '1000'}},
            {'family': 'process', 'opcode': 2, 'time': 11, 'data': {'ProcessId': '100'}},
        ]

    def test_payload_thread_lifetime_and_irp_own_actual_file_result(self):
        value = parse_events(self.records(), 100, [0, 0, 0])
        self.assertTrue(value['complete'])
        self.assertTrue(any(e['pid'] == 101 and e.get('path') == 'C:\\prepared\\missing'
                            and e['result'] == '0xc0000034' for e in value['events']))
        self.assertTrue(any(e['pid'] == 101 and e.get('network') for e in value['events']))

    def test_header_pid_cannot_replace_unknown_issuing_thread(self):
        records = self.records()
        records[4]['data']['TTID'] = '7777'
        with self.assertRaisesRegex(ValueError, 'thread'):
            parse_events(records, 100, [0, 0, 0])

    def test_missing_process_end_and_loss_each_refuse_completeness(self):
        for records, loss in [(self.records()[:-1], [0, 0, 0]),
                              (self.records(), [0, 1, 0])]:
            with self.subTest(loss=loss):
                with self.assertRaises(ValueError):
                    parse_events(records, 100, loss)

    def test_unknown_lifetime_opcode_is_not_hidden_by_valid_images(self):
        for family in ('process', 'thread'):
            with self.subTest(family=family):
                records = self.records() + [
                    {'family': 'image', 'opcode': 10, 'time': 2, 'data': {'PID': '100', 'FileName': r'C:\archway.exe'}},
                    {'family': 'image', 'opcode': 10, 'time': 4, 'data': {'PID': '101', 'FileName': r'C:\helper.exe'}},
                    {'family': family, 'opcode': 99, 'time': 7, 'data': {'ProcessId': '101', 'TThreadId': '1010'}},
                ]
                with self.assertRaisesRegex(ValueError, 'unsupported'):
                    parse_events(records, 100, [0, 0, 0])

    def test_termination_notifications_cannot_replace_actual_process_exit(self):
        notifications = [dict(family='process', opcode=opcode, time=9,
                              data={'ProcessId': '101'}) for opcode in (11, 39)]
        self.assertEqual(parse_events(self.records() + notifications, 100, [0, 0, 0])['pids'], [100, 101])
        with self.assertRaisesRegex(ValueError, 'terminal'):
            parse_events([r for r in self.records() if not (r['family'] == 'process' and r['opcode'] == 2)]
                         + notifications, 100, [0, 0, 0])

    def test_cleanup_keeps_file_identity_until_close_and_pointer_case_is_numeric(self):
        records = self.records()
        records[4]['data']['FileKey'] = '0xABC'
        records[4]['data']['OpenPath'] = r'C:\prepared\missing'
        operations = [dict(family='file', opcode=32, time=1,
                           data={'FileObject': '0xabc', 'FileName': r'C:\prepared\missing'})]
        for point, opcode in ((7, 65), (11, 66)):
            operations += [dict(family='file', opcode=opcode, time=point,
                                data={'TTID': '1010', 'IrpPtr': str(point),
                                      'FileObject': '0x456', 'FileKey': '0xABC'}),
                           dict(family='file', opcode=76, time=point + 1,
                                data={'IrpPtr': str(point), 'NtStatus': '0'})]
        operations += [dict(family='file', opcode=74, time=9,
                            data={'TTID': '1010', 'IrpPtr': '0x124', 'FileObject': '0x456'}),
                       dict(family='file', opcode=76, time=10,
                            data={'IrpPtr': '0x124', 'NtStatus': '0'})]
        for record in records[7:]:
            record['time'] += 20
        value = parse_events(records + operations, 100, [0, 0, 0])
        self.assertEqual([event['path'] for event in value['events'] if event['operation'].startswith('file_')],
                         [r'C:\prepared\missing'] * 2)

    def test_actual_inherited_stdout_query_resolves_late_file_key_name(self):
        # Exact identities/times and relevant payload fields from run52167302129.
        # This finite excerpt verifies association, not whole-host trace coverage.
        records = [
            dict(family='process', opcode=1, time=17984034930421089,
                 data={'ProcessId': '1336', 'ParentId': '8848'}),
            dict(family='thread', opcode=1, time=17984034930422582,
                 data={'ProcessId': '1336', 'TThreadId': '6468'}),
            dict(family='file', opcode=74, time=17984034930560884,
                 data={'FileObject': '0xFFFFC78B8D9A44C0', 'FileKey': '0xFFFF8085290DAA20',
                       'IrpPtr': '0xFFFFC78B8CD61A28', 'TTID': '6468', 'InfoClass': '18'}),
            dict(family='file', opcode=76, time=17984034930560913,
                 data={'IrpPtr': '0xFFFFC78B8CD61A28', 'NtStatus': '0x80000005'}),
            dict(family='file', opcode=32, time=17984034931093904,
                 data={'FileKey': '0xFFFF8085290DAA20',
                       'FileName': r'\Device\HarddiskVolume5\a\_temp\archway-observer-preflight\0.stdout'}),
            dict(family='thread', opcode=2, time=17984034931128780,
                 data={'ProcessId': '1336', 'TThreadId': '6468'}),
            dict(family='process', opcode=2, time=17984034931131309, data={'ProcessId': '1336'}),
        ]
        value = parse_events(records, 1336, [0, 0, 0])
        self.assertEqual(value['events'], [{'pid': 1336, 'operation': 'file_74',
            'path': r'\Device\HarddiskVolume5\a\_temp\archway-observer-preflight\0.stdout',
            'result': '0x80000005'}])

    def test_file_key_deletion_separates_late_name_generations(self):
        records = self.records()
        records[4]['opcode'] = 74
        records[4]['data'].pop('OpenPath')
        records[4]['data']['FileKey'] = '0xabc'
        for record in records[7:]:
            record['time'] += 10
        records += [
            dict(family='file', opcode=35, time=6, data={'FileKey': '0xabc', 'FileName': r'C:\outside\old'}),
            dict(family='file', opcode=32, time=7, data={'FileKey': '0xABC', 'FileName': r'C:\prepared\new'}),
            dict(family='file', opcode=74, time=8,
                 data={'FileObject': '0x456', 'FileKey': '0xabc', 'TTID': '1010', 'IrpPtr': '0x124'}),
            dict(family='file', opcode=76, time=9, data={'IrpPtr': '0x124', 'NtStatus': '0'}),
        ]
        value = parse_events(records, 100, [0, 0, 0])
        self.assertEqual([e['path'] for e in value['events'] if e['operation'].startswith('file_')],
                         [r'C:\outside\old', r'C:\prepared\new'])

    def test_file_key_cannot_overwrite_a_same_numbered_file_object(self):
        records = self.records()
        records[4]['data']['OpenPath'] = r'C:\blocked\secret'
        for record in records[7:]:
            record['time'] += 10
        records += [dict(family='file', opcode=32, time=6,
                         data={'FileKey': '0x456', 'FileName': r'C:\allowed\other'}),
                    dict(family='file', opcode=74, time=7,
                         data={'FileObject': '0x456', 'FileKey': '0x999', 'TTID': '1010', 'IrpPtr': '0x124'}),
                    dict(family='file', opcode=76, time=8, data={'IrpPtr': '0x124', 'NtStatus': '0'})]
        value = parse_events(records, 100, [0, 0, 0])
        self.assertEqual([e['path'] for e in value['events'] if e['operation'].startswith('file_')],
                         [r'C:\blocked\secret'] * 2)

    def test_late_file_key_names_must_be_unique_and_observed(self):
        for paths in ([], [r'C:\one', r'C:\two'], ['same_tick_delete']):
            with self.subTest(paths=paths):
                records = self.records()
                records[4]['data'].pop('OpenPath')
                records[4]['data']['FileKey'] = '0xabc'
                if paths == ['same_tick_delete']:
                    records += [dict(family='file', opcode=35, time=5,
                                     data={'FileKey': '0xabc', 'FileName': r'C:\old'})]
                else:
                    records += [dict(family='file', opcode=32, time=7 + index,
                                     data={'FileKey': '0xabc', 'FileName': path})
                                for index, path in enumerate(paths)]
                with self.assertRaisesRegex(ValueError, 'FileObject path'):
                    parse_events(records, 100, [0, 0, 0])

    def test_non_actor_close_invalidates_file_object_before_reuse(self):
        for closing_thread in ('7000', '8180'):
            records = self.records()
            for record in records[7:]:
                record['time'] += 10
            records += [dict(family='process', opcode=1, time=0, data={'ProcessId': '999', 'ParentId': '10'}),
                        dict(family='thread', opcode=1, time=1, data={'ProcessId': '999', 'TThreadId': '7000'}),
                        dict(family='file', opcode=66, time=7,
                             data={'FileObject': '0x456', 'FileKey': '0xabc', 'TTID': closing_thread, 'IrpPtr': '0xaaa'}),
                        dict(family='file', opcode=74, time=8,
                             data={'FileObject': '0x456', 'FileKey': '0x999', 'TTID': '1010', 'IrpPtr': '0x124'}),
                        dict(family='file', opcode=76, time=9, data={'IrpPtr': '0x124', 'NtStatus': '0'}),
                        dict(family='thread', opcode=2, time=30, data={'ProcessId': '999', 'TThreadId': '7000'}),
                        dict(family='process', opcode=2, time=31, data={'ProcessId': '999'})]
            with self.subTest(closing_thread=closing_thread), self.assertRaisesRegex(ValueError, 'FileObject path'):
                parse_events(records, 100, [0, 0, 0])

    def test_release_completion_is_bookkeeping_and_cannot_complete_an_input_irp(self):
        for opcode in (65, 66):
            records = self.records() + [dict(family='file', opcode=opcode, time=12,
                data={'FileObject': '0xdead', 'TTID': '8180', 'IrpPtr': '0x124'})]
            with self.subTest(opcode=opcode):
                value = parse_events(records, 100, [0, 0, 0])
                self.assertEqual([event['operation'] for event in value['events']], ['file_64', 'tcp_10'])
                records[5]['time'] = 13
                records[-1]['data']['IrpPtr'] = '0x123'
                with self.assertRaisesRegex(ValueError, 'overlapping'):
                    parse_events(records, 100, [0, 0, 0])

    def test_release_irp_cannot_be_reused_by_an_input_before_its_completion(self):
        records = self.records() + [dict(family='file', opcode=65, time=6,
            data={'FileObject': '0xdead', 'TTID': '8180', 'IrpPtr': '0x124'}),
            dict(family='file', opcode=67, time=7,
                 data={'FileObject': '0x456', 'TTID': '1010', 'IrpPtr': '0x124'})]
        with self.assertRaisesRegex(ValueError, 'overlapping'):
            parse_events(records, 100, [0, 0, 0])

    def test_retired_thread_cannot_acquire_or_change_input_through_any_file_operation(self):
        for opcode in (64, 67, 68, 72, 73, 74):
            for token in ('0x456', '0x999'):
                with self.subTest(opcode=opcode, token=token):
                    records = self.records() + [dict(family='file', opcode=opcode, time=12,
                        data={'FileObject': token, 'TTID': '1010', 'IrpPtr': '0x124'})]
                    with self.assertRaisesRegex(ValueError, 'thread'):
                        parse_events(records, 100, [0, 0, 0])

    def test_release_metadata_requires_its_documented_numeric_fields(self):
        for invalid in ('object', 'thread', 'irp', 'key'):
            data = {'FileObject': '0x456', 'TTID': '1010', 'IrpPtr': '0x124', 'FileKey': '0xabc'}
            data[{'object': 'FileObject', 'thread': 'TTID', 'irp': 'IrpPtr', 'key': 'FileKey'}[invalid]] = 'opaque'
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                parse_events(self.records() + [dict(family='file', opcode=66, time=12, data=data)], 100, [0, 0, 0])


class WindowsManifestTest(unittest.TestCase):
    def metadata(self):
        # Named payloads published by Microsoft/Tx's Kernel File/Network/
        # Process schemas. Actual Windows capture must also match its OS report.
        specifications = [
            ('File', 'edd08927-9cc4-4e65-b970-c2560fb5c289',
             ['FILENAME', 'FILEIO', 'OP_END', 'CREATE', 'READ', 'WRITE', 'DELETE_PATH',
              'RENAME_SETLINK_PATH', 'CREATE_NEW_FILE'],
             [(12, 12, [('Irp', 'Pointer'), ('IssuingThreadId', 'UInt32'),
                        ('FileObject', 'Pointer'), ('FileName', 'UnicodeString')]),
              (24, 24, [('Irp', 'Pointer'), ('Status', 'UInt32')])]),
            ('Network', '7dd42a49-5329-4832-8dfd-43d979153a88', ['IPV4', 'IPV6'],
             [(12, 10, [('PID', 'UInt32')])]),
            ('Process', '22fb2cd6-0e7b-422b-a0c7-2fad1fd0e716', ['IMAGE'],
             [(5, 5, [('ProcessID', 'UInt32'), ('ImageName', 'UnicodeString')])]),
        ]
        result = []
        for name, guid, keywords, events in specifications:
            prefix = 'WINEVENT_KEYWORD_' if name == 'Process' else 'KERNEL_' + name.upper() + '_KEYWORD_'
            result.append({'Name': 'Microsoft-Windows-Kernel-' + name, 'Id': guid,
                'Keywords': [{'Name': prefix + value, 'Value': 1 << (index + 4)}
                             for index, value in enumerate(keywords)],
                'Events': [{'Id': identity, 'Version': 1, 'Task': task,
                            'TaskName': {12: 'Create', 24: 'OperationEnd'}.get(task) if name == 'File'
                                else 'ImageLoad' if name == 'Process' else 'KERNEL_NETWORK_TASK_TCPIP',
                            'Template': '<template>' + ''.join(
                                '<data name="' + field + '" inType="win:' + kind + '"/>'
                                for field, kind in fields) + '</template>'}
                           for identity, task, fields in events]})
        return result

    def test_host_manifest_payloads_retain_paths_status_pid_and_images(self):
        xml = '<Events>'
        values = [(0, 12, {'Irp': '0x123', 'IssuingThreadId': '1010', 'FileObject': '0x456',
                          'FileName': r'C:\prepared\missing'}),
                  (0, 24, {'Irp': '0x123', 'Status': '3221225524'}),
                  (1, 12, {'PID': '101'}),
                  (2, 5, {'ProcessID': '101', 'ImageName': r'C:\archway.exe'})]
        for index, identity, data in values:
            xml += ('<Event><System><Provider Guid="{' + self.metadata()[index]['Id'] + '}"/>'
                    '<EventID>' + str(identity) + '</EventID><Version>1</Version><Opcode>0</Opcode>'
                    '<TimeCreated SystemTime="1970-01-01T00:00:00.0000005Z"/></System><EventData>' +
                    ''.join('<Data Name="' + key + '">' + value + '</Data>' for key, value in data.items()) +
                    '</EventData></Event>')
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / 'trace.xml'
            path.write_text(xml + '</Events>')
            path.with_suffix('.providers.json').write_text(json.dumps(self.metadata()))
            records = WindowsTraceTest().records()
            # Replace the equivalent authored operations, retaining real
            # process/thread lifetime guards independently of the XML decoder.
            records = records[:4] + decode_xml(path) + records[7:]
            value = parse_events(records, 100, [0, 0, 0])
            self.assertTrue(any(e.get('path') == r'C:\prepared\missing'
                                and e['result'] == '0xc0000034' for e in value['events']))
            self.assertTrue(any(e['pid'] == 101 and e.get('network') for e in value['events']))
            self.assertTrue(any(e.get('path') == r'C:\archway.exe' for e in value['events']))
            self.assertEqual(value['manifest_sources'],
                             [hashlib.sha256(path.with_suffix('.providers.json').read_bytes()).hexdigest()])

    def test_manifest_mismatches_remain_unclassified(self):
        xml = r'''<Events><Event><System><Provider Guid="{22fb2cd6-0e7b-422b-a0c7-2fad1fd0e716}"/>
<EventID>5</EventID><Version>1</Version><Opcode>0</Opcode>
<TimeCreated SystemTime="1970-01-01T00:00:00Z"/></System><EventData>
<Data Name="ProcessID">101</Data><Data Name="ImageName">C:\archway.exe</Data>
</EventData></Event></Events>'''
        for mismatch in ('missing', 'version', 'type', 'task', 'opaque'):
            with self.subTest(mismatch=mismatch), tempfile.TemporaryDirectory() as temporary:
                path = Path(temporary) / 'trace.xml'
                path.write_text(xml)
                metadata = self.metadata()
                event = metadata[2]['Events'][0]
                if mismatch == 'version':
                    event['Version'] = 2
                elif mismatch == 'type':
                    event['Template'] = event['Template'].replace('win:UInt32', 'win:UnicodeString')
                elif mismatch == 'task':
                    event['TaskName'] = 'UnclassifiedImage'
                elif mismatch == 'opaque':
                    path.write_text(xml.replace('<EventData>', '<BinaryEventData>00</BinaryEventData><EventData>', 1))
                if mismatch != 'missing':
                    path.with_suffix('.providers.json').write_text(json.dumps(metadata))
                with self.assertRaises(ValueError):
                    decode_xml(path)

    def test_capture_enables_manifest_domains_without_classic_file_io(self):
        api = mock.Mock()
        api.StartTraceW.return_value = api.EnableTraceEx2.return_value = 0
        with tempfile.TemporaryDirectory() as temporary, \
                mock.patch.object(ctypes, 'WinDLL', return_value=api, create=True), \
                mock.patch.dict(os.environ, {'SystemRoot': temporary}), \
                mock.patch('windows_operations.subprocess.run', return_value=
                           subprocess.CompletedProcess([], 0, json.dumps(self.metadata()), '')):
            session = KernelSession(Path(temporary) / 'trace.etl')
            session.start()
            with self.subTest(classic_flags=True):
                self.assertEqual(session.properties.EnableFlags, 0x10000003)
            with self.subTest(manifest_domains=True):
                self.assertEqual(api.EnableTraceEx2.call_count, 3)
            with self.subTest(manifest_keywords=True):
                self.assertEqual(sorted(call.args[4] for call in api.EnableTraceEx2.call_args_list),
                                 [16, 48, 8176])

    def test_failed_manifest_enable_stops_only_the_new_session(self):
        api = mock.Mock()
        def start(handle, name, properties):
            ctypes.cast(handle, ctypes.POINTER(ctypes.c_uint64))[0] = 0xa140
            return 0
        api.StartTraceW.side_effect = start
        api.ControlTraceW.return_value = 0
        api.EnableTraceEx2.return_value = 5
        with tempfile.TemporaryDirectory() as temporary, \
                mock.patch.object(ctypes, 'WinDLL', return_value=api, create=True), \
                mock.patch.dict(os.environ, {'SystemRoot': temporary}), \
                mock.patch('windows_operations.subprocess.run', return_value=
                           subprocess.CompletedProcess([], 0, json.dumps(self.metadata()), '')):
            session = KernelSession(Path(temporary) / 'trace.etl')
            with self.assertRaises(OSError):
                session.start()
            self.assertEqual(api.ControlTraceW.call_count, 1)
            handle, name, _, action = api.ControlTraceW.call_args.args
            self.assertEqual(getattr(handle, 'value', handle), 0xa140)
            self.assertEqual(name, session.name)
            self.assertEqual(action, 1)  # EVENT_TRACE_CONTROL_STOP.


if __name__ == '__main__':
    unittest.main()
