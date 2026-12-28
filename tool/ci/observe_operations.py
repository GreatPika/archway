"""Bounded installed-command operation evidence; no timing or resource profiling."""

import argparse
import ast
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import posixpath
import re
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import time

MAX_TRACE = 64 * 1024 * 1024


def wait_actor_exit(child, timeout):
    # WNOWAIT retains the root's kernel identity until the owned group has
    # been stopped. Popen.wait is deliberately the final, reaping operation.
    deadline = time.monotonic() + timeout
    if not hasattr(os, 'waitid'):
        import ctypes
        # Darwin SDK sys/signal.h: siginfo_t. Python omits os.waitid there.
        class SignalInfo(ctypes.Structure):
            _fields_ = [('signo', ctypes.c_int), ('error', ctypes.c_int), ('code', ctypes.c_int),
                        ('pid', ctypes.c_int), ('uid', ctypes.c_uint32), ('status', ctypes.c_int),
                        ('address', ctypes.c_void_p), ('value', ctypes.c_void_p),
                        ('band', ctypes.c_long), ('padding', ctypes.c_ulong * 7)]
        waitid = ctypes.CDLL(None, use_errno=True).waitid
        waitid.argtypes = [ctypes.c_int, ctypes.c_uint32, ctypes.POINTER(SignalInfo), ctypes.c_int]
        waitid.restype = ctypes.c_int
    while True:
        if hasattr(os, 'waitid'):
            info = os.waitid(os.P_PID, child.pid, os.WEXITED | os.WNOWAIT | os.WNOHANG)
            pid = info.si_pid if info is not None else 0
        else:
            info = SignalInfo()
            if waitid(os.P_PID, child.pid, ctypes.byref(info), os.WEXITED | os.WNOWAIT | os.WNOHANG):
                raise OSError(ctypes.get_errno(), 'owned actor wait failed')
            pid = info.pid
        if pid == child.pid:
            return
        if pid != 0:
            raise ValueError('owned actor wait identity changed')
        if time.monotonic() >= deadline:
            raise subprocess.TimeoutExpired(child.args, timeout)
        time.sleep(0.01)


def stop_actor_group(child):
    try:
        os.killpg(child.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass
    except PermissionError:
        # Darwin reports EPERM for a group containing only waitable zombies.
        # Confirm its actual membership below; EPERM alone proves nothing.
        if hasattr(os, 'waitid'):
            raise
    wait_actor_exit(child, 30)
    if not hasattr(os, 'waitid'):
        import ctypes
        library = ctypes.CDLL('/usr/lib/libproc.dylib', use_errno=True)
        query = library.proc_listpids
        query.argtypes = [ctypes.c_uint32, ctypes.c_uint32, ctypes.c_void_p, ctypes.c_int]
        query.restype = ctypes.c_int
        deadline = time.monotonic() + 30
        while True:
            members = (ctypes.c_int * 64)()
            count = query(2, child.pid, members, ctypes.sizeof(members))  # PROC_PGRP_ONLY.
            if count <= 0 or count >= ctypes.sizeof(members) or count % ctypes.sizeof(ctypes.c_int):
                raise ValueError('incomplete owned actor group membership')
            pids = set(members[:count // ctypes.sizeof(ctypes.c_int)])
            if child.pid not in pids or any(pid <= 0 for pid in pids):
                raise ValueError('owned waitable group identity changed')
            if pids == {child.pid}:
                return
            if time.monotonic() >= deadline:
                raise ValueError('owned actor group did not finish cleanup')
            time.sleep(0.01)


def strace_calls(text):
    calls, pending = [], {}
    seen, ended = set(), set()
    for line in text.splitlines():
        prefix = re.fullmatch(r"\s*(\d+)\s+(.*)", line)
        if prefix is None:
            raise ValueError("unrecognized strace record")
        pid, body = int(prefix[1]), prefix[2]
        seen.add(pid)
        if body.startswith("+++"):
            if not re.fullmatch(r'\+\+\+ (?:exited with \d+|killed by SIG\w+(?: \(core dumped\))?) \+\+\+', body):
                raise ValueError('unknown process terminal record')
            ended.add(pid)
            continue
        if body.startswith("---"):
            continue
        if body.endswith("<unfinished ...>"):
            if pid in pending:
                raise ValueError("overlapping unfinished syscall")
            pending[pid] = (len(calls), body.removesuffix("<unfinished ...>"))
            calls.append(None)
            continue
        resumed = re.match(r"<\.\.\. (\w+) resumed>(.*)", body)
        if resumed:
            if pid not in pending:
                raise ValueError("unmatched resumed syscall")
            slot, prefix = pending.pop(pid)
            if not prefix.startswith(resumed[1] + '('):
                raise ValueError('resumed syscall kind mismatch')
            calls[slot] = (pid, prefix + resumed[2])
        else:
            calls.append((pid, body))
    if pending:
        raise ValueError('missing process terminal accounting for unfinished syscall')
    return calls, seen, ended


def parse_strace(text, directory):
    # Interpret fork effects at issuance, even when another task is logged
    # before its return. Slots keep that causal order without a second sort.
    calls, seen, ended = strace_calls(text)
    events, directories = [], {}
    for pid, body in calls:
        call = re.fullmatch(r"(\w+)\((.*)\)\s+=\s+(.*)", body)
        if call is None:
            raise ValueError("unrecognized strace syscall")
        operation, arguments, result = call.groups()
        cwd = directories.setdefault(pid, PurePosixPath(directory))
        entry = {"pid": pid, "operation": operation, "result": result}
        quoted = re.search(r'"(?:\\.|[^"\\])*"', arguments)
        if quoted:
            if arguments[quoted.end():].lstrip().startswith("..."):
                raise ValueError("truncated syscall path")
            path = ast.literal_eval(quoted[0]).encode("latin1").decode("utf8", "surrogateescape")
            base = cwd
            if not path.startswith('/') and operation in (
                    'openat', 'openat2', 'newfstatat', 'fstatat64', 'statx', 'faccessat', 'faccessat2',
                    'readlinkat', 'execveat', 'utimensat', 'renameat', 'renameat2', 'linkat', 'unlinkat',
                    'mkdirat', 'mknodat', 'fchmodat', 'fchmodat2', 'fchownat', 'name_to_handle_at'):
                descriptor = re.match(r'(AT_FDCWD|-?\d+)(?:<([^>]+)>)?,\s*$', arguments[:quoted.start()])
                if descriptor is None:
                    raise ValueError('unresolved syscall directory descriptor')
                if descriptor[2] is not None:
                    label = ast.literal_eval('"' + descriptor[2] + '"').encode('latin1').decode('utf8', 'surrogateescape')
                    if not label.startswith('/') or label.endswith(' (deleted)'):
                        raise ValueError('unresolved syscall directory descriptor')
                    base = PurePosixPath(label)
                elif descriptor[1] != 'AT_FDCWD':
                    raise ValueError('unresolved syscall directory descriptor')
            entry["path"] = posixpath.normpath(str(base / path))
        if operation in ('open', 'openat', 'openat2', 'creat', 'open_by_handle_at') and re.match(r'\d', result):
            descriptor = re.fullmatch(r'\d+<([^>]+)>', result)
            if descriptor is None:
                raise ValueError('unresolved syscall file endpoint')
            endpoint = ast.literal_eval('"' + descriptor[1] + '"').encode('latin1').decode('utf8', 'surrogateescape')
            if not endpoint.startswith('/') or endpoint.endswith(' (deleted)'):
                raise ValueError('unresolved syscall file endpoint')
            entry['resolved_path'] = posixpath.normpath(endpoint)
        if "AF_INET" in arguments:
            entry["network"] = True
        if operation in ("clone", "clone3", "fork", "vfork") and result.isdigit():
            child = int(result)
            seen.add(child)
            directories.setdefault(child, cwd)
        if operation == "chdir" and result == "0" and "path" in entry:
            directories[pid] = PurePosixPath(entry["path"])
        events.append(entry)
    if not seen or seen != ended:
        raise ValueError("missing process terminal accounting")
    return {"events": events, "complete": True, "pids": sorted(seen)}


class OperationObserver:
    def __init__(self, output, blocked=(), executables=()):
        self.output = Path(output)
        self.output.mkdir(parents=True, exist_ok=True)
        self.blocked = [str(Path(path).resolve()) for path in blocked]
        self.executables = [str(Path(path).resolve()) for path in executables]
        self.receipts = []

    def capture(self, command, directory, environment):
        trace = self.output / (str(len(self.receipts)) + ".trace")
        session = None
        if sys.platform == "darwin":
            profile = '(version 1)(allow default)(deny network*)'
            allowed = self.allowed_executables(command)
            filters = ''.join('(literal ' + json.dumps(path) + ')' for path in allowed)
            profile += '(deny process-exec (require-not (require-any ' + filters + ')))'
            for path in self.blocked:
                profile += '(deny file-read* (subpath ' + json.dumps(path) + '))'
            prefix = ["/usr/bin/sandbox-exec", "-p", profile]
            trace.write_text(profile)
        elif sys.platform.startswith("linux"):
            tracer = shutil.which("strace")
            if tracer is None:
                raise ValueError("strace is required for Linux archive evidence")
            prefix = [tracer, "-f", "--kill-on-exit", "-q", "-y", "-xx", "-s", "4096", "-e", "trace=%process,%file,%network",
                      "-o", str(trace)]
        else:
            from windows_operations import KernelSession
            trace = trace.with_suffix('.etl')
            session = KernelSession(trace)
            session.start()
            prefix = []
        limiter = None
        if os.name != 'nt':
            if signal.getsignal(signal.SIGCHLD) != signal.SIG_DFL:
                raise ValueError('owned actor requires exclusive child reaping')
            import resource
            def limit_files():
                resource.setrlimit(resource.RLIMIT_FSIZE, (MAX_TRACE, MAX_TRACE))
            limiter = limit_files
        out_path, err_path = trace.with_suffix(".stdout"), trace.with_suffix(".stderr")
        job = None
        try:
            if session is not None:
                # Use separate temporary actor stdio; copy artifacts back only
                # after stopping the trace, keeping the archive directory idle.
                session.streams = tempfile.TemporaryDirectory(prefix='archway-observed-streams-')
                out_path, err_path = [Path(session.streams.name) / name for name in ('stdout', 'stderr')]
            with out_path.open("wb") as out_file, err_path.open("wb") as err_file:
                if session is not None:
                    from windows_operations import prepare_capture_streams
                    session.preparation = prepare_capture_streams((out_path, err_path), environment)
                if os.name == 'nt':
                    from windows_operations import ActorJob
                    job = ActorJob()
                child = subprocess.Popen([*prefix, *map(str, command)], cwd=directory, env=environment,
                                         stdout=out_file, stderr=err_file, preexec_fn=limiter,
                                         start_new_session=os.name != 'nt',
                                         creationflags=4 if os.name == 'nt' else 0)
                group_stopped = False
                try:
                    if job is not None:
                        job.assign_and_resume(child)
                    else:
                        wait_actor_exit(child, 120)
                        stop_actor_group(child)
                        group_stopped = True
                    child.wait(timeout=120)
                    if job is not None:
                        job.wait_empty()
                except BaseException:
                    try:
                        if job is not None:
                            job.terminate()
                        elif not group_stopped:
                            # The root is still unreaped: its group identity
                            # cannot have been reassigned to another process.
                            stop_actor_group(child)
                    finally:
                        if child.returncode is None:
                            child.kill()
                        child.wait(timeout=30)
                    if job is not None:
                        job.wait_empty()
                    raise
        finally:
            try:
                if job is not None:
                    job.close()
            finally:
                if session is not None:
                    try:
                        loss = session.stop()
                    finally:
                        streams = getattr(session, 'streams', None)
                        if streams is not None:
                            try:
                                for path, suffix in ((out_path, '.stdout'), (err_path, '.stderr')):
                                    if path.is_file():
                                        if path.stat().st_size >= MAX_TRACE:
                                            raise ValueError('operation stream size limit exceeded')
                                        shutil.copyfile(path, trace.with_suffix(suffix))
                            finally:
                                streams.cleanup()
                    out_path, err_path = trace.with_suffix('.stdout'), trace.with_suffix('.stderr')
        if any(path.stat().st_size >= MAX_TRACE for path in (trace, out_path, err_path)):
            raise ValueError("operation trace size limit exceeded")
        out, err = out_path.read_text(encoding="utf-8"), err_path.read_text(encoding="utf-8")
        if session is not None:
            from windows_operations import decode_xml, parse_events, device_paths, normalize_paths
            xml = trace.with_suffix('.xml')
            decoder = Path(os.environ['SystemRoot']) / 'System32/tracerpt.exe'
            subprocess.run([str(decoder), str(trace), '-o', str(xml), '-of', 'XML', '-y'],
                           check=True, capture_output=True, timeout=120)
            if xml.stat().st_size > MAX_TRACE * 8:
                raise ValueError('decoded Windows trace size limit')
            observed = normalize_paths(parse_events(decode_xml(xml), child.pid, loss), device_paths())
            observed['preparation'] = session.preparation
        elif sys.platform.startswith("linux"):
            observed = parse_strace(trace.read_text(), directory)
        else:
            observed = {"kernel_network_denied": True, "kernel_read_denials": self.blocked, "complete": True}
        self.receipts.append({"command": list(map(str, command)), "driver_pid": child.pid,
                              "returncode": child.returncode, "trace": str(trace),
                              "trace_sha256": hashlib.sha256(trace.read_bytes()).hexdigest(),
                              "observation": observed})
        return subprocess.CompletedProcess(command, child.returncode, out, err)

    def run(self, command, directory, environment):
        # Launch the caller-selected trusted image by its canonical identity;
        # observed descendant executable paths still require exact admission.
        command = [str(Path(command[0]).resolve(strict=True)), *command[1:]]
        result = self.capture(command, directory, environment)
        observed = self.receipts[-1]["observation"]
        events = observed.get('events', [])
        if os.name == 'nt':
            images = {e['pid'] for e in events if e['operation'].startswith('image_')
                      and e.get('path', '').casefold().endswith('.exe')}
            if images != set(observed['pids']):
                raise ValueError('missing actual actor executable image identity')
        for event in events:
            if event.get("network"):
                raise ValueError("installed command attempted a network operation")
            path = os.path.normcase(event.get("path", ""))
            executable = event['operation'] in ('execve', 'execveat') or (
                event['operation'].startswith('image_') and path.casefold().endswith('.exe'))
            if executable and path not in {os.path.normcase(p) for p in self.allowed_executables(command)}:
                raise ValueError('installed command attempted an untrusted executable: ' + path)
            for endpoint in (path, os.path.normcase(event.get('resolved_path', ''))):
                if any(endpoint == os.path.normcase(root) or endpoint.startswith(os.path.normcase(root) + os.sep)
                       for root in self.blocked):
                    raise ValueError("installed command accessed blocked build/archive input: " + endpoint)
        return result

    def allowed_executables(self, command):
        launcher = Path(command[0]).resolve()
        suffix = '.exe' if os.name == 'nt' else ''
        helper = launcher.parent / 'private' / ('archway-typescript' + suffix)
        executables = {str(launcher), str(helper), *self.executables}
        if os.name == 'nt':
            from windows_operations import system_console_host
            executables.add(system_console_host())
        return sorted(executables)

    def save(self):
        (self.output / "operations.json").write_text(json.dumps(self.receipts, indent=2) + "\n")


def calibration_program():
    return """import json,os,socket,sys
from pathlib import Path
value={'pid':os.getpid()}
for name,path in zip(('readable','missing','denied'),sys.argv[1:4]):
    try:
        value[name]=Path(path).read_text()
    except FileNotFoundError:
        value[name]='missing'
    except PermissionError:
        value[name]='denied'
if sys.platform.startswith('linux'):
    directory=os.open(sys.argv[5],os.O_RDONLY)
    try:
        with os.fdopen(os.open('via-descriptor',os.O_RDONLY,dir_fd=directory)) as stream:
            value['descriptor']=stream.read()
    finally:
        os.close(directory)
try:
    s=socket.create_connection(('127.0.0.1',int(sys.argv[4])),timeout=2)
    s.close()
    value['network']='allowed'
except PermissionError:
    value['network']='denied'
print(json.dumps(value))
"""


def calibrate(output):
    with tempfile.TemporaryDirectory(prefix="archway-operation-calibration-") as temporary:
        root = Path(temporary).resolve()
        readable, missing, denied = root / 'readable', root / 'missing', root / 'blocked/denied'
        readable.write_text('known bytes')
        denied.parent.mkdir()
        denied.write_text('known denied bytes')
        descriptor = root / 'alternate/via-descriptor'
        descriptor.parent.mkdir()
        descriptor.write_text('known descriptor bytes')
        server = socket.socket()
        locked = None
        try:
            server.bind(('127.0.0.1', 0))
            server.listen(8)
            port = server.getsockname()[1]
            program = calibration_program()
            parent = ('import subprocess,sys; r=subprocess.run([sys.executable,"-c",' + repr(program) +
                      ',*sys.argv[1:]],capture_output=True,text=True); '
                      'sys.stdout.write(r.stdout);sys.stderr.write(r.stderr);sys.exit(r.returncode)')
            command = [sys.executable,'-c',parent,str(readable),str(missing),str(denied),str(port)]
            if sys.platform.startswith('linux'):
                command.append(str(descriptor.parent))
            control = subprocess.run(command,capture_output=True,text=True,check=True)
            baseline = json.loads(control.stdout)
            assert baseline['readable']=='known bytes' and baseline['missing']=='missing', baseline
            assert baseline['denied']=='known denied bytes' and baseline['network']=='allowed', baseline
            if sys.platform.startswith('linux'):
                assert baseline['descriptor']=='known descriptor bytes', baseline
            if os.name == 'nt':
                import ctypes
                kernel = ctypes.WinDLL('kernel32',use_last_error=True)
                kernel.CreateFileW.argtypes=[ctypes.c_wchar_p,ctypes.c_uint32,ctypes.c_uint32,
                                             ctypes.c_void_p,ctypes.c_uint32,ctypes.c_uint32,ctypes.c_void_p]
                kernel.CreateFileW.restype=ctypes.c_void_p
                locked=kernel.CreateFileW(str(denied),0x80000000,0,None,3,0,None)
                if locked == ctypes.c_void_p(-1).value:
                    raise OSError(ctypes.get_last_error(),'denied-read calibration setup failed')
            elif sys.platform.startswith('linux'):
                if os.geteuid()==0:
                    raise ValueError('denied-read calibration requires an unprivileged actor')
                denied.chmod(0)
            interpreters = [sys.executable]
            framework_python = Path(sys.prefix) / 'Resources/Python.app/Contents/MacOS/Python'
            if sys.platform == 'darwin' and framework_python.is_file():
                interpreters.append(framework_python)
            observer=OperationObserver(output,[denied.parent],interpreters)
            result=observer.capture(command,root,dict(os.environ))
            assert result.returncode==0 and not result.stderr, result
            actual=json.loads(result.stdout)
            assert actual['pid'] != observer.receipts[-1]['driver_pid'], actual
            assert actual['readable']=='known bytes' and actual['missing']=='missing', actual
            assert actual['denied']=='denied', actual
            if sys.platform.startswith('linux'):
                assert actual['descriptor']=='known descriptor bytes', actual
            if sys.platform=='darwin':
                assert actual['network']=='denied', actual
                control_exec = [sys.executable, '-c', "import subprocess; subprocess.run(['/usr/bin/true'],check=True)"]
                subprocess.run(control_exec, check=True)
                rejected = observer.capture(control_exec, root, dict(os.environ))
                assert rejected.returncode != 0 and 'Operation not permitted' in rejected.stderr, rejected
            else:
                assert actual['network']=='allowed', actual
                events=observer.receipts[-1]['observation']['events']
                paths={os.path.normcase(e.get('path','')) for e in events}
                assert all(os.path.normcase(str(p)) in paths for p in (readable,missing,denied)), paths
                if sys.platform.startswith('linux'):
                    assert str(descriptor) in paths, paths
                for path, diagnoses in ((missing, ('ENOENT', '0xc0000034', '0xc000003a')),
                                        (denied, ('EACCES', 'EPERM', '0xc0000022', '0xc0000043'))):
                    failures=[e for e in events if os.path.normcase(e.get('path','')) == os.path.normcase(str(path))
                              and any(code.lower() in str(e['result']).lower() for code in diagnoses)]
                    assert failures, ('missing calibrated operation failure', path, events)
                assert any(e.get('network') for e in events)
                assert len(observer.receipts[-1]['observation']['pids'])>=2
                if os.name == 'nt':
                    images = {e['pid'] for e in events if e['operation'].startswith('image_')
                              and e.get('path', '').casefold().endswith('.exe')}
                    assert images == set(observer.receipts[-1]['observation']['pids']), images
                network=[sys.executable,'-c',"import socket; socket.create_connection(('127.0.0.1',"+str(port)+"),timeout=2)"]
                try:
                    observer.run(network,root,dict(os.environ))
                except ValueError as error:
                    assert 'network' in str(error), error
                else:
                    raise AssertionError('network operation escaped the evidence guard')
            if sys.platform.startswith('linux'):
                target, alias = denied.parent / 'alias-target', root / 'allowed-alias'
                target.write_text('known alias bytes')
                alias.symlink_to(target)
                alias_command = [sys.executable, '-c', 'from pathlib import Path;import sys;print(Path(sys.argv[1]).read_text())', str(alias)]
                baseline = subprocess.run(alias_command, capture_output=True, text=True, check=True)
                assert baseline.stdout == 'known alias bytes\n' and not baseline.stderr, baseline
                try:
                    observer.run(alias_command, root, dict(os.environ))
                except ValueError as error:
                    assert 'blocked build/archive input' in str(error), error
                else:
                    raise AssertionError('symlink endpoint escaped the evidence guard')
                assert any(e.get('path') == str(alias) and e.get('resolved_path') == str(target)
                           for e in observer.receipts[-1]['observation']['events'])
            observer.save()
            return {'calibrated':True,'platform':sys.platform,'positive_control':True,
                    'descendant_control':True,'network_control':True,'denied_control':True,'missing_control':True}
        finally:
            if locked is not None:
                kernel.CloseHandle.argtypes=[ctypes.c_void_p]
                kernel.CloseHandle(locked)
            if sys.platform.startswith('linux'):
                denied.chmod(0o600)
            server.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("preflight",))
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    result = calibrate(args.output)
    (args.output / "calibration.json").write_text(json.dumps(result, indent=2) + "\n")


if __name__ == "__main__":
    main()
