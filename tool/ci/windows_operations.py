"""Windows-only ETW capture; portable decoding refuses unknown or lost evidence."""

import ctypes
import struct
import bisect
import datetime
import hashlib
import json
import os
import ntpath
from pathlib import Path
import subprocess
import sys
import time
import uuid
import re
import xml.etree.ElementTree as ET

PROVIDERS = {
    '3d6fa8d0-fe05-11d0-9dda-00c04fd7ba7c': 'process',
    '3d6fa8d1-fe05-11d0-9dda-00c04fd7ba7c': 'thread',
    '90cbdc39-4a3e-11d1-84f4-0000f80464e3': 'file',
    '9a280ac0-c8e0-11d1-84e2-00c04fb998a2': 'tcp',
    'bf3a50c5-a9c9-4988-a005-2df0b7c80f80': 'udp',
    '2cb15d1d-5fc1-11d2-abe1-00a0c911f518': 'image',
    '3d6fa8d4-fe05-11d0-9dda-00c04fd7ba7c': 'disk',
}

MANIFESTS = {
    'edd08927-9cc4-4e65-b970-c2560fb5c289': ('File',
        'FILENAME FILEIO OP_END CREATE READ WRITE DELETE_PATH RENAME_SETLINK_PATH CREATE_NEW_FILE'),
    '7dd42a49-5329-4832-8dfd-43d979153a88': ('Network', 'IPV4 IPV6'),
    '22fb2cd6-0e7b-422b-a0c7-2fad1fd0e716': ('Process', 'IMAGE'),
}
FILE_TASKS = dict(enumerate(('NameCreate NameDelete Create Cleanup Close Read Write SetInformation '
    'SetDelete Rename DirEnum Flush QueryInformation FSCTL OperationEnd DirNotify DeletePath '
    'RenamePath SetLinkPath SetLink CreateNewFile SetSecurity QuerySecurity SetEA QueryEA').split(), 10))


def prepare_capture_streams(paths, environment):
    # This one trusted maintainer child precedes the product tree. Real writes
    # obtain kernel FileKey/name witnesses even for an otherwise empty stderr.
    script = r'''import sys
for path in sys.argv[1:]:
    with open(path,'r+b') as stream:
        stream.write(b'\0')
        stream.flush()
        stream.seek(0)
        stream.truncate(0)
'''
    command = [str(Path(sys.executable).resolve(strict=True)), '-c', script, *map(str, paths)]
    child = subprocess.Popen(command, env=environment, stdin=subprocess.DEVNULL,
                             stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    try:
        _, error = child.communicate(timeout=30)
    except BaseException:
        if child.poll() is None:
            child.kill()
        child.wait(timeout=30)
        child.stderr.close()
        raise
    if child.returncode != 0 or error or any(path.stat().st_size for path in paths):
        raise ValueError('owned capture stream preparation failed: ' + error.decode('utf8', 'replace'))
    return {'role': 'capture-stream-names', 'pid': child.pid, 'exit_code': child.returncode}


class ActorJob:
    """One unnamed, non-breakaway job, assigned before its actor can run."""

    def __init__(self):
        class BasicLimits(ctypes.Structure):
            _fields_ = [('reserved_times', ctypes.c_int64 * 2), ('flags', ctypes.c_uint32),
                        ('working_sets', ctypes.c_size_t * 2), ('active_limit', ctypes.c_uint32),
                        ('affinity', ctypes.c_size_t), ('priority', ctypes.c_uint32),
                        ('scheduling', ctypes.c_uint32)]
        class ExtendedLimits(ctypes.Structure):
            _fields_ = [('basic', BasicLimits), ('reserved_io', ctypes.c_uint64 * 6),
                        ('reserved_memory', ctypes.c_size_t * 4)]
        # These ABI fields are zeroed padding/reserved policy inputs. Only
        # KILL_ON_JOB_CLOSE is enabled; no resource accounting is requested.
        self.api = ctypes.WinDLL('kernel32', use_last_error=True)
        signatures = {
            'CreateJobObjectW': ([ctypes.c_void_p, ctypes.c_wchar_p], ctypes.c_void_p),
            'SetInformationJobObject': ([ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p, ctypes.c_uint32], ctypes.c_int),
            'AssignProcessToJobObject': ([ctypes.c_void_p, ctypes.c_void_p], ctypes.c_int),
            'TerminateJobObject': ([ctypes.c_void_p, ctypes.c_uint32], ctypes.c_int),
            'QueryInformationJobObject': ([ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p,
                                          ctypes.c_uint32, ctypes.c_void_p], ctypes.c_int),
            'CloseHandle': ([ctypes.c_void_p], ctypes.c_int),
            'CreateToolhelp32Snapshot': ([ctypes.c_uint32, ctypes.c_uint32], ctypes.c_void_p),
            'Thread32First': ([ctypes.c_void_p, ctypes.c_void_p], ctypes.c_int),
            'Thread32Next': ([ctypes.c_void_p, ctypes.c_void_p], ctypes.c_int),
            'OpenThread': ([ctypes.c_uint32, ctypes.c_int, ctypes.c_uint32], ctypes.c_void_p),
            'GetProcessIdOfThread': ([ctypes.c_void_p], ctypes.c_uint32),
            'ResumeThread': ([ctypes.c_void_p], ctypes.c_uint32),
        }
        for name, (arguments, result) in signatures.items():
            function = getattr(self.api, name)
            function.argtypes, function.restype = arguments, result
        self.handle = self.api.CreateJobObjectW(None, None)
        self.check(self.handle)
        try:
            limits = ExtendedLimits()
            limits.basic.flags = 0x2000  # JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE.
            self.check(self.api.SetInformationJobObject(self.handle, 9, ctypes.byref(limits), ctypes.sizeof(limits)))
        except BaseException:
            self.close()
            raise

    def check(self, value):
        if not value:
            raise OSError(ctypes.get_last_error(), 'owned actor job operation failed')
        return value

    def assign_and_resume(self, child):
        # CPython Popen retains this process handle, preventing PID reuse.
        self.check(self.api.AssignProcessToJobObject(self.handle, int(child._handle)))
        class ThreadEntry(ctypes.Structure):
            _fields_ = [('size', ctypes.c_uint32), ('usage', ctypes.c_uint32),
                        ('tid', ctypes.c_uint32), ('pid', ctypes.c_uint32),
                        ('priority', ctypes.c_int32), ('delta', ctypes.c_int32), ('flags', ctypes.c_uint32)]
        snapshot = self.api.CreateToolhelp32Snapshot(4, 0)  # TH32CS_SNAPTHREAD.
        if snapshot == ctypes.c_void_p(-1).value or not snapshot:
            raise OSError(ctypes.get_last_error(), 'owned actor thread snapshot failed')
        threads = []
        try:
            entry = ThreadEntry()
            entry.size = ctypes.sizeof(entry)
            found = self.api.Thread32First(snapshot, ctypes.byref(entry))
            self.check(found)
            while found:
                if entry.size < ThreadEntry.pid.offset + 4:
                    raise ValueError('incomplete actor thread identity')
                if entry.pid == child.pid:
                    threads.append(entry.tid)
                entry.size = ctypes.sizeof(entry)
                found = self.api.Thread32Next(snapshot, ctypes.byref(entry))
            if ctypes.get_last_error() != 18 or len(threads) != 1:  # ERROR_NO_MORE_FILES.
                raise ValueError('ambiguous suspended actor thread identity')
        finally:
            self.api.CloseHandle(snapshot)
        thread = self.check(self.api.OpenThread(0x0802, False, threads[0]))
        try:
            if self.api.GetProcessIdOfThread(thread) != child.pid:
                raise ValueError('actor thread process identity changed')
            if self.api.ResumeThread(thread) != 1:
                raise ValueError('actor primary thread was not suspended exactly once')
        finally:
            self.api.CloseHandle(thread)

    def terminate(self):
        self.check(self.api.TerminateJobObject(self.handle, 1))

    def wait_empty(self):
        # The tiny list needs no growing PID inventory: MORE_DATA means the
        # job is nonempty. Unknown/missing counters never mean zero actors.
        deadline = time.monotonic() + 30
        while True:
            buffer = ctypes.create_string_buffer(8 + ctypes.sizeof(ctypes.c_size_t))
            struct.pack_into('<II', buffer, 0, 0xffffffff, 0xffffffff)
            length = ctypes.c_uint32()
            result = self.api.QueryInformationJobObject(self.handle, 3, buffer, len(buffer), ctypes.byref(length))
            if result:
                assigned, listed = struct.unpack_from('<II', buffer)
                if length.value < 8:
                    raise ValueError('missing owned actor job membership')
                if assigned == listed == 0:
                    return
            elif ctypes.get_last_error() != 234:  # ERROR_MORE_DATA.
                self.check(result)
            if time.monotonic() >= deadline:
                raise ValueError('owned actor job did not finish cleanup')
            time.sleep(0.01)

    def close(self):
        if self.handle:
            handle, self.handle = self.handle, None
            self.check(self.api.CloseHandle(handle))


def manifest_index(reports):
    result = {}
    for report in reports:
        guid = report['Id'].strip('{}').lower()
        if guid not in MANIFESTS or guid in result:
            raise ValueError('unexpected or duplicate OS manifest provider')
        name, keywords = MANIFESTS[guid]
        if report['Name'] != 'Microsoft-Windows-Kernel-' + name:
            raise ValueError('OS manifest provider name/GUID mismatch')
        prefix = 'WINEVENT_KEYWORD_' if name == 'Process' else 'KERNEL_' + name.upper() + '_KEYWORD_'
        values = {item['Name']: parse_integer(item['Value']) for item in report['Keywords']}
        if len(values) != len(report['Keywords']):
            raise ValueError('duplicate OS manifest keyword')
        mask = 0
        for keyword in keywords.split():
            value = values.get(prefix + keyword)
            if type(value) is not int or not 0 < value < 1 << 64:
                raise ValueError('missing or invalid OS manifest keyword: ' + prefix + keyword)
            mask |= value
        events = {}
        for event in report['Events']:
            key = (event['Id'], event['Version'])
            if key in events:
                raise ValueError('duplicate OS manifest event identity')
            template = ET.fromstring(event['Template']) if event['Template'] else ET.Element('template')
            fields, names = {}, set()
            for item in template:
                if item.tag.rsplit('}', 1)[-1] != 'data' or not item.get('name') or not item.get('inType'):
                    raise ValueError('unsupported OS manifest payload schema')
                if item.get('name').casefold() in names:
                    raise ValueError('duplicate OS manifest payload field')
                names.add(item.get('name').casefold())
                fields[item.get('name')] = item.get('inType')
            events[key] = (event['Task'], event['TaskName'], fields)
        result[guid] = (mask, events)
    if set(result) != set(MANIFESTS):
        raise ValueError('missing authoritative OS provider metadata')
    return result


def query_manifest_metadata(path):
    # ProviderMetadata reads registered OS schemas; no downloaded manifests or
    # project/PATH supplied tools participate in this maintainer-only witness.
    names = ','.join("'Microsoft-Windows-Kernel-" + value[0] + "'" for value in MANIFESTS.values())
    script = r'''$ErrorActionPreference='Stop'
[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new($false)
@(foreach($name in @(''' + names + r''')) {
  $p=[System.Diagnostics.Eventing.Reader.ProviderMetadata]::new($name)
  try {
    [pscustomobject]@{Name=$p.Name;Id=$p.Id.ToString();
      Keywords=@($p.Keywords | ForEach-Object {[pscustomobject]@{Name=$_.Name;Value=('0x{0:X}' -f $_.Value)}});
      Events=@($p.Events | ForEach-Object {[pscustomobject]@{Id=$_.Id;Version=$_.Version;
        Task=$_.Task.Value;TaskName=$_.Task.Name;Template=[string]$_.Template}})}
  } finally {$p.Dispose()}
}) | ConvertTo-Json -Depth 8 -Compress
'''
    executable = Path(os.environ['SystemRoot']) / 'System32/WindowsPowerShell/v1.0/powershell.exe'
    report = subprocess.run([str(executable), '-NoProfile', '-NonInteractive', '-Command', script],
                            capture_output=True, text=True, encoding='utf-8-sig', timeout=30)
    path.write_text(report.stdout, encoding='utf8')
    path.with_suffix('.stderr').write_text(report.stderr, encoding='utf8')
    report.check_returncode()
    return manifest_index(json.loads(report.stdout))


def manifest_record(guid, identity, version, data, manifests):
    if guid not in manifests or (identity, version) not in manifests[guid][1]:
        raise ValueError('event missing from authoritative OS manifest metadata')
    task, task_name, fields = manifests[guid][1][identity, version]
    if set(data) != set(fields):
        raise ValueError('event payload disagrees with authoritative OS manifest metadata')
    for name, kind in fields.items():
        if name.casefold() in ('pid', 'processid', 'threadid', 'issuingthreadid', 'irp', 'fileobject', 'filekey'):
            if kind not in ('win:UInt32', 'win:UInt64', 'win:Pointer'):
                raise ValueError('unsupported OS manifest identity type')
    data = dict(data)
    if guid == 'edd08927-9cc4-4e65-b970-c2560fb5c289':
        if FILE_TASKS.get(task) != task_name:
            raise ValueError('unsupported manifest file operation')
        for source, target in (('Irp', 'IrpPtr'), ('Status', 'NtStatus'), ('IssuingThreadId', 'TTID'),
                               ('ThreadId', 'TTID'), ('FilePath', 'OpenPath')):
            if source in data:
                data[target] = data.pop(source)
        if task in (12, 30):
            data['OpenPath'] = data.pop('FileName')
        return 'file', {10: 32, 11: 35, 12: 64, 30: 64}.get(task, task + 52), data
    if guid == '7dd42a49-5329-4832-8dfd-43d979153a88':
        if {10: 'KERNEL_NETWORK_TASK_TCPIP', 11: 'KERNEL_NETWORK_TASK_UDPIP'}.get(task) != task_name:
            raise ValueError('unsupported manifest network operation')
        return 'tcp' if task == 10 else 'udp', identity, data
    if {5: 'ImageLoad', 6: 'ImageUnload'}.get(task) != task_name:
        raise ValueError('unsupported manifest image operation')
    data['FileName'] = data.pop('ImageName')
    return 'image', 10 if task == 5 else 2, data


def field(data, *names, required=True):
    values = {key.lower(): value for key, value in data.items()}
    for name in names:
        if name.lower() in values:
            return values[name.lower()]
    if required:
        raise ValueError('missing ETW payload field: ' + '/'.join(names))
    return None


def parse_integer(value):
    return int(str(value), 16 if str(value).lower().startswith('0x') else 10)


def lifetimes(records, family):
    active, result = {}, []
    for record in records:
        if record['family'] != family:
            continue
        if family == 'process' and record['opcode'] in (11, 39):
            # Terminate/Defunct notifications never stand in for an End event.
            parse_integer(field(record['data'], 'ProcessId'))
            continue
        if record['opcode'] not in (1, 2, 3, 4):
            raise ValueError('unsupported ETW ' + family + ' lifetime opcode')
        data, point = record['data'], record['point']
        pid = parse_integer(field(data, 'ProcessId'))
        identity = pid if family == 'process' else parse_integer(field(data, 'TThreadId', 'ThreadId'))
        if record['opcode'] in (1, 3):
            if identity in active:
                if record['opcode'] == 3:
                    continue
                raise ValueError('overlapping ETW lifetime')
            value = {'id': identity, 'pid': pid, 'start': point if record['opcode'] == 1 else (-1, -1),
                     'end': None, 'parent': parse_integer(field(data, 'ParentId')) if family == 'process' else None}
            result.append(value)
            active[identity] = value
        elif identity in active:
            value = active.pop(identity)
            value['end'] = point if record['opcode'] == 2 else None
        elif record['opcode'] == 2:
            result.append({'id': identity, 'pid': pid, 'start': (-1, -1), 'end': point, 'parent': None})
    return result


def index_lifetimes(values):
    result = {}
    for value in values:
        starts, entries = result.setdefault(value['id'], ([], []))
        starts.append(value['start'])
        entries.append(value)
    return result


def latest_lifetime(index, identity, point):
    starts, entries = index.get(identity, ([], []))
    position = bisect.bisect_right(starts, point) - 1
    if position < 0:
        return None
    return entries[position]


def lifetime_at(index, identity, point):
    value = latest_lifetime(index, identity, point)
    if value is None:
        return None
    return value if value['end'] is None or point <= value['end'] else None


def lifetime_key(value):
    return None if value is None else (value['id'], value['start'])


def associate_file_keys(records):
    # NameCreate can follow an inherited handle's operations. Keep references
    # to each key generation until the complete trace supplies its unique name;
    # NameDelete closes that generation, never naming a later reuse.
    current, retired, pending_creates, opened = {}, {}, {}, {}
    for record in records:
        if record['family'] != 'file':
            continue
        opcode, data = record['opcode'], record['data']
        naming = opcode in (0, 32, 35, 36)
        irp = field(data, 'IrpPtr', 'Irp', required=False)
        irp = parse_integer(irp) if irp is not None else None
        if opcode == 76:
            witness = pending_creates.pop(irp, None)
            if witness is not None:
                witness['confirmed'] = parse_integer(field(data, 'NtStatus')) == 0
            continue
        witness = None
        if not naming:
            token = field(data, 'FileObject', required=False)
            token = parse_integer(token) if token is not None else None
            if opcode == 64:
                # This cache contains only direct Create naming witnesses;
                # the later FileObject path cache cannot feed derived names back.
                opened.pop(token, None)
                path = field(data, 'OpenPath', required=False)
                if token and path:
                    opened[token] = {'path': path, 'time': record['time'], 'confirmed': False}
                    if irp:
                        pending_creates[irp] = opened[token] if irp not in pending_creates else None
            elif irp:
                # A different operation cannot complete an unconfirmed Create.
                pending_creates.pop(irp, None)
            witness = opened.get(token)
            if opcode == 66:
                opened.pop(token, None)
        key = field(data, 'FileKey', *(['FileObject'] if naming else []), required=False)
        key = parse_integer(key) if key is not None else None
        if not key:
            continue
        if key not in current:
            current[key] = {'paths': set(), 'create_paths': set(), 'start': retired.get(key), 'end': None}
        segment = current[key]
        if naming:
            path = field(data, 'FileName', 'OpenPath', required=False)
            if path:
                segment['paths'].add(path)
            if opcode == 35:
                segment['end'] = retired[key] = record['time']
                del current[key]
        else:
            record['file_key_names'] = segment
            if (witness is not None and witness['confirmed'] and
                    (segment['start'] is None or witness['time'] > segment['start'])):
                segment['create_paths'].add(witness['path'])


def parse_events(records, root_pid, loss):
    if len(loss) != 3 or any(type(value) is not int or value != 0 for value in loss):
        raise ValueError('lost ETW events or buffers')
    manifests = sorted({record['manifest_sha256'] for record in records if 'manifest_sha256' in record})
    if len(manifests) > 1:
        raise ValueError('conflicting OS manifest receipts')
    records = [dict(record, point=(record['time'], index)) for index, record in enumerate(records)]
    records.sort(key=lambda record: record['point'])
    associate_file_keys(records)
    processes, threads = lifetimes(records, 'process'), lifetimes(records, 'thread')
    process_index, thread_index = index_lifetimes(processes), index_lifetimes(threads)
    roots = [value for value in processes if value['id'] == root_pid and value['start'][0] >= 0]
    if not roots:
        raise ValueError('missing actual root process start')
    # Popen retains the root process handle until after decoding, preventing
    # reuse of its PID. An earlier ended generation can precede that root.
    root = roots[-1]
    actors = [root]
    actor_keys = {lifetime_key(root)}
    for value in processes:
        if value is root:
            continue
        parent = lifetime_at(process_index, value['parent'], value['start'])
        if lifetime_key(parent) in actor_keys:
            actors.append(value)
            actor_keys.add(lifetime_key(value))
    if any(value['end'] is None for value in actors):
        raise ValueError('missing actor process terminal event')
    events, objects, pending = [], {}, {}
    for record in records:
        family, opcode, data, point = record['family'], record['opcode'], record['data'], record['point']
        if family in ('process', 'thread'):
            continue
        if family == 'disk':
            # Physical completion records are auxiliary to the logical file
            # operations above; the latter require issuing-thread attribution.
            continue
        if family == 'file' and opcode in (0, 32, 35, 36):
            continue
        if family == 'file' and opcode == 76:
            token = parse_integer(field(data, 'IrpPtr', 'Irp'))
            if token in pending:
                value = pending.pop(token)
                result = hex(parse_integer(field(data, 'NtStatus')) & 0xffffffff)
                if value is not None:
                    value['result'] = result
            continue
        if family == 'file' and opcode in (65, 66):
            # Cleanup/Close release handles/object references, not input access.
            # Their schema remains validated; Close always retires this object.
            token = parse_integer(field(data, 'FileObject'))
            parse_integer(field(data, 'TTID', 'IssuingThreadId', 'ThreadId'))
            key = field(data, 'FileKey', required=False)
            if key is not None:
                parse_integer(key)
            if opcode == 66:
                objects.pop(token, None)
            irp = field(data, 'IrpPtr', 'Irp', required=False)
            if irp is not None:
                irp = parse_integer(irp)
                if irp in pending:
                    raise ValueError('overlapping ETW IRP')
                # A release completion cannot be mistaken for an input result.
                # A release still in flight at STOP is not an unfinished read.
                pending[irp] = None
            continue
        if family == 'file':
            path = field(data, 'OpenPath', required=False)
            token = field(data, 'FileObject', required=False)
            token = parse_integer(token) if token is not None else None
            names = record.get('file_key_names')
            object_state = objects.get(token)
            if (object_state is not None and names is not None and
                    object_state['key_names'] is not None and object_state['key_names'] is not names):
                objects.pop(token, None)
                object_state = None
            if token and opcode == 64:
                object_state = None
                objects.pop(token, None)
                if path:
                    object_state = objects[token] = {'path': path, 'key_names': names}
            tid = parse_integer(field(data, 'TTID', 'IssuingThreadId', 'ThreadId'))
            thread = lifetime_at(thread_index, tid, point)
            process = lifetime_at(process_index, thread['pid'], point) if thread is not None else None
            if (thread is not None and lifetime_key(process) in actor_keys and
                    lifetime_key(lifetime_at(process_index, thread['pid'], thread['start'])) != lifetime_key(process)):
                raise ValueError('inconsistent ETW thread/process generation')
            if thread is None:
                raise ValueError('unattributed ETW issuing thread')
            if process is None:
                raise ValueError('unattributed ETW issuing process lifetime')
            path = path or (object_state['path'] if object_state is not None else None)
            if path is None and names is not None:
                # FileKey Name events name the file itself; Create may contain
                # an 8.3/request alias. Use Create evidence only when unnamed.
                paths = names['paths'] or names['create_paths']
                if len(paths) == 1 and names['start'] != record['time'] and names['end'] != record['time']:
                    path = next(iter(paths))
            if token and path:
                if object_state is None:
                    object_state = objects[token] = {'path': path, 'key_names': names}
                if object_state['key_names'] is None:
                    object_state['key_names'] = names
            if lifetime_key(process) not in actor_keys:
                continue
            if path is None:
                raise ValueError('unresolved ETW FileObject path')
            value = {'pid': process['pid'], 'operation': 'file_' + str(opcode), 'path': path, 'result': None}
            irp = field(data, 'IrpPtr', 'Irp', required=False)
            if irp:
                irp = parse_integer(irp)
                if irp in pending:
                    raise ValueError('overlapping ETW IRP')
                pending[irp] = value
            else:
                raise ValueError('missing ETW operation completion identity')
            events.append(value)
        elif family in ('tcp', 'udp', 'image'):
            process = lifetime_at(process_index, parse_integer(field(data, 'PID', 'ProcessId')), point)
            if process is None:
                raise ValueError('unattributed ETW payload process lifetime')
            if lifetime_key(process) not in actor_keys:
                continue
            value = {'pid': process['pid'], 'operation': family + '_' + str(opcode), 'result': 'observed'}
            if family == 'image':
                value['path'] = field(data, 'FileName')
            else:
                value['network'] = True
            events.append(value)
        else:
            raise ValueError('unknown ETW evidence family')
    if any(value is not None for value in pending.values()) or any(value['result'] is None for value in events):
        raise ValueError('missing ETW file operation terminal result')
    return {'complete': True, 'events': events, 'pids': sorted({value['pid'] for value in actors}),
            'loss': loss, 'manifest_sources': manifests}


def timestamp_ticks(value):
    match = re.fullmatch(r'(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)(?:\.(\d{1,9}))?(?:Z|\+00:00)', value)
    if match is None:
        raise ValueError('unsupported ETW timestamp')
    base = datetime.datetime.strptime(match[1], '%Y-%m-%dT%H:%M:%S').replace(tzinfo=datetime.timezone.utc)
    fraction = (match[2] or '').ljust(7, '0')
    if any(value != '0' for value in fraction[7:]):
        raise ValueError('ETW timestamp exceeds 100ns precision')
    return int(base.timestamp()) * 10000000 + int(fraction[:7])


def decode_xml(path):
    records = []
    metadata = Path(path).with_suffix('.providers.json')
    metadata_bytes = metadata.read_bytes() if metadata.is_file() else None
    manifests = manifest_index(json.loads(metadata_bytes)) if metadata_bytes is not None else {}
    metadata_sha256 = hashlib.sha256(metadata_bytes).hexdigest() if metadata_bytes is not None else None
    for _, event in ET.iterparse(path, events=('end',)):
        if event.tag.rsplit('}', 1)[-1] != 'Event':
            continue
        system = event.find('{*}System')
        if system is None:
            raise ValueError('missing ETW event system identity')
        provider = system.find('{*}Provider')
        guid = provider.get('Guid', '').strip('{}').lower() if provider is not None else ''
        if guid in ('', '9e814aad-3204-11d2-9a82-006008a86939'):
            guid = event.findtext('{*}ExtendedTracingInfo/{*}EventGuid', '').strip('{}').lower()
        opcode = int(system.findtext('{*}Opcode'))
        if guid == '68fdd900-4a3e-11d1-84f4-0000f80464e3':
            if opcode not in (0, 5, 8, 32, 80):
                raise ValueError('unsupported ETW log metadata opcode')
            if opcode == 0:
                values = {item.get('Name'): item.text for item in event.findall('{*}EventData/{*}Data')}
                if len(values) != len(event.findall('{*}EventData/{*}Data')):
                    raise ValueError('duplicate ETW header field')
                if any(parse_integer(field(values, name)) != 0 for name in ('EventsLost', 'BuffersLost')):
                    raise ValueError('lost ETW header events or buffers')
                if parse_integer(field(values, 'PointerSize')) != 8:
                    raise ValueError('unsupported ETW pointer size')
            event.clear()  # ETW log metadata, not an actor operation.
            continue
        if guid not in PROVIDERS and guid not in MANIFESTS:
            raise ValueError('unknown ETW provider: ' + guid)
        data = {}
        for field_node in event.findall('{*}EventData/{*}Data'):
            name = field_node.get('Name')
            if name is None or name in data:
                raise ValueError('missing or duplicate ETW field name')
            data[name] = field_node.text or ''
        raw = event.findtext('{*}ProcessingErrorData/{*}EventPayload') or event.findtext('{*}BinaryEventData')
        if raw is not None:
            payload = bytes.fromhex(raw)
            if guid != '3d6fa8d1-fe05-11d0-9dda-00c04fd7ba7c' or system.findtext('{*}Version') != '3' or opcode not in (1, 2, 3, 4):
                raise ValueError('opaque ETW operation payload')
            # Microsoft ThreadTraceData v3: fixed 64-bit prefix then UTF-16 name.
            # PID/TID are the first two uint32 values, never header identities.
            if data or len(payload) < 74 or len(payload) % 2 or payload[-2:] != b'\0\0':
                raise ValueError('invalid ETW thread v3 payload')
            pid, tid = struct.unpack_from('<II', payload)
            data = {'ProcessId': str(pid), 'TThreadId': str(tid)}
        if guid in MANIFESTS:
            family, opcode, data = manifest_record(guid, int(system.findtext('{*}EventID')),
                                                   int(system.findtext('{*}Version')), data, manifests)
        else:
            family = PROVIDERS[guid]
        time = timestamp_ticks(system.find('{*}TimeCreated').get('SystemTime'))
        if family == 'thread' and opcode == 72:
            # Classic ThreadSetName v2 changes a label, never a lifetime.
            if (system.findtext('{*}Version') != '2' or
                    set(data) != {'ProcessId', 'ThreadId', 'ThreadName'} or
                    any(not 0 <= parse_integer(data[name]) <= 0xffffffff
                        for name in ('ProcessId', 'ThreadId'))):
                raise ValueError('unsupported ETW thread name metadata')
            event.clear()
            continue
        records.append({'family': family, 'opcode': opcode,
                        'time': time, 'data': data})
        if guid in MANIFESTS:
            records[-1]['manifest_sha256'] = metadata_sha256
        event.clear()
    if not records:
        raise ValueError('empty ETW trace')
    return records


class WnodeHeader(ctypes.Structure):
    _fields_ = [('BufferSize', ctypes.c_uint32), ('ProviderId', ctypes.c_uint32),
                ('HistoricalContext', ctypes.c_uint64), ('TimeStamp', ctypes.c_int64),
                ('Guid', ctypes.c_ubyte * 16), ('ClientContext', ctypes.c_uint32), ('Flags', ctypes.c_uint32)]


class TraceProperties(ctypes.Structure):
    _fields_ = [('Wnode', WnodeHeader)] + [(name, ctypes.c_uint32) for name in (
        'BufferSize', 'MinimumBuffers', 'MaximumBuffers', 'MaximumFileSize', 'LogFileMode',
        'FlushTimer', 'EnableFlags', 'AgeLimit', 'NumberOfBuffers', 'FreeBuffers', 'EventsLost',
        'BuffersWritten', 'LogBuffersLost', 'RealTimeBuffersLost')] + [
        ('LoggerThreadId', ctypes.c_void_p), ('LogFileNameOffset', ctypes.c_uint32),
        ('LoggerNameOffset', ctypes.c_uint32)]


class KernelSession:
    """Own one bounded sequential system logger; never stop another session."""
    def __init__(self, path):
        self.path = Path(path)
        self.name = 'Archway Distribution Verification'
        filename = (str(self.path) + '\0').encode('utf-16-le')
        logger = (self.name + '\0').encode('utf-16-le')
        size = ctypes.sizeof(TraceProperties)
        if max(len(filename), len(logger)) > 2048:
            raise ValueError('Windows trace name limit')
        self.buffer = ctypes.create_string_buffer(size + 4096)
        self.properties = TraceProperties.from_buffer(self.buffer)
        props = self.properties
        props.Wnode.BufferSize = len(self.buffer)
        props.Wnode.ClientContext = 1
        props.Wnode.Flags = 0x00020000  # WNODE_FLAG_TRACED_GUID.
        guid = uuid.uuid5(uuid.NAMESPACE_URL, 'https://github.com/GreatPika/archway/tool/ci/windows_operations')
        props.Wnode.Guid[:] = guid.bytes_le  # Private system logger, not SystemTraceControlGuid.
        props.BufferSize, props.MinimumBuffers, props.MaximumBuffers = 64, 16, 64
        props.MaximumFileSize = 64
        props.LogFileMode = 0x02000001  # SYSTEM_LOGGER_MODE | FILE_MODE_SEQUENTIAL; never circular.
        # Classic process/thread rundowns establish pre-existing lifetimes.
        # File/network/image operations use named OS manifest payloads instead
        # of opaque classic file opcodes. No system configuration/profile data.
        props.EnableFlags = 0x10000003  # NO_SYSCONFIG | PROCESS | THREAD.
        props.LogFileNameOffset, props.LoggerNameOffset = size, size + 2048
        ctypes.memmove(ctypes.addressof(self.buffer) + size, filename, len(filename))
        ctypes.memmove(ctypes.addressof(self.buffer) + size + 2048, logger, len(logger))
        self.handle = ctypes.c_uint64()
        self.api = ctypes.WinDLL('advapi32', use_last_error=True)
        self.api.StartTraceW.argtypes = [ctypes.POINTER(ctypes.c_uint64), ctypes.c_wchar_p, ctypes.c_void_p]
        self.api.StartTraceW.restype = ctypes.c_uint32
        self.api.ControlTraceW.argtypes = [ctypes.c_uint64, ctypes.c_wchar_p, ctypes.c_void_p, ctypes.c_uint32]
        self.api.ControlTraceW.restype = ctypes.c_uint32
        self.api.EnableTraceEx2.argtypes = [ctypes.c_uint64, ctypes.c_void_p, ctypes.c_uint32,
            ctypes.c_ubyte, ctypes.c_uint64, ctypes.c_uint64, ctypes.c_uint32, ctypes.c_void_p]
        self.api.EnableTraceEx2.restype = ctypes.c_uint32

    def start(self):
        manifests = query_manifest_metadata(self.path.with_suffix('.providers.json'))
        result = self.api.StartTraceW(ctypes.byref(self.handle), self.name, self.buffer)
        if result != 0:
            raise OSError(result, 'Windows observer unavailable; no existing session was adopted or stopped')
        try:
            for guid, (mask, _) in manifests.items():
                native_guid = (ctypes.c_ubyte * 16).from_buffer_copy(uuid.UUID(guid).bytes_le)
                result = self.api.EnableTraceEx2(self.handle, native_guid, 1, 5, mask, 0, 10000, None)
                if result != 0:
                    raise OSError(result, 'Windows manifest operation provider could not be enabled: ' + guid)
        except BaseException:
            self.stop()
            raise

    def stop(self):
        props = self.properties
        props.LogFileNameOffset = 0
        # A zero-filled input cannot prove that STOP populated its statistics.
        # An unmodified sentinel makes the trace uncalibrated, never clean.
        props.EventsLost = props.LogBuffersLost = props.RealTimeBuffersLost = 0xffffffff
        result = self.api.ControlTraceW(self.handle, self.name, self.buffer, 1)
        if result != 0:
            raise OSError(result, 'owned Windows trace could not be stopped and accounted')
        return [props.EventsLost, props.LogBuffersLost, props.RealTimeBuffersLost]


def system_console_host():
    kernel = ctypes.WinDLL('kernel32', use_last_error=True)
    kernel.GetSystemDirectoryW.argtypes = [ctypes.c_wchar_p, ctypes.c_uint32]
    kernel.GetSystemDirectoryW.restype = ctypes.c_uint32
    buffer = ctypes.create_unicode_buffer(32768)
    length = kernel.GetSystemDirectoryW(buffer, len(buffer))
    if (not 0 < length < len(buffer) or not ntpath.splitdrive(buffer.value)[0] or
            not ntpath.isabs(buffer.value)):
        raise ValueError('unconfirmed Windows system directory')
    return ntpath.join(buffer.value, 'conhost.exe')


def device_paths():
    kernel = ctypes.WinDLL('kernel32', use_last_error=True)
    kernel.QueryDosDeviceW.argtypes = [ctypes.c_wchar_p, ctypes.c_wchar_p, ctypes.c_uint32]
    kernel.QueryDosDeviceW.restype = ctypes.c_uint32
    result = {}
    for drive in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ':
        buffer = ctypes.create_unicode_buffer(32768)
        if kernel.QueryDosDeviceW(drive + ':', buffer, len(buffer)):
            result[buffer.value.casefold()] = drive + ':'
    return result


def normalize_paths(value, devices):
    for event in value['events']:
        path = event.get('path')
        if path is None:
            continue
        if path.startswith('\\??\\'):
            path = path[4:]
        if path.casefold().startswith('\\device\\namedpipe\\'):
            event['path'], event['ipc'] = path.casefold(), True
            continue  # The framed compiler and supervised stdio use local pipes.
        for device, drive in devices.items():
            if path.casefold().startswith(device + '\\'):
                path = drive + path[len(device):]
                break
        if not ntpath.splitdrive(path)[0] or not ntpath.isabs(path):
            raise ValueError('unresolved Windows operation path: ' + path)
        event['path'] = ntpath.normcase(ntpath.normpath(path))
    return value
