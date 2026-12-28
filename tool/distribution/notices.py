"""Copy license notices from the prepared build graph, without downloads."""

import json
from pathlib import Path
from urllib.parse import urljoin, urlparse
from urllib.request import url2pathname
import zipfile

LICENSE_NAMES = {'license', 'license.txt', 'license.md', 'copying', 'notice', 'notice.txt'}


def collect_notices(root, work, dart, target):
    parts = []
    def append(label, data):
        parts.append(('===== ' + label + ' =====\n').encode() + data + b'\n')
    append('Go runtime', (work / 'go/LICENSE').read_bytes())
    info = (work / 'out' / target / 'build-info.txt').read_text()
    for line in info.splitlines():
        fields = line.split()
        if fields[:1] != ['dep']:
            continue
        module, version = fields[1:3]
        escaped = ''.join('!' + c.lower() if c.isupper() else c for c in module)
        path = work / 'modules/cache/download' / escaped / '@v' / (version + '.zip')
        prefix = module + '@' + version + '/'
        with zipfile.ZipFile(path) as package:
            licenses = [name for name in package.namelist() if name.startswith(prefix)
                        and name[len(prefix):].casefold() in LICENSE_NAMES]
            if not licenses:
                raise ValueError('Missing prepared dependency license: ' + module)
            for name in sorted(licenses):
                append(module + '@' + version + '/' + name[len(prefix):], package.read(name))
    sdk = dart.resolve().parent.parent
    append('Dart SDK', (sdk / 'LICENSE').read_bytes())
    config = root / '.dart_tool/package_config.json'
    for package in json.loads(config.read_text())['packages']:
        if package['name'] == 'archway':
            continue  # The root LICENSE already accompanies the executable.
        uri = urlparse(urljoin(config.as_uri(), package['rootUri']))
        if uri.scheme != 'file':
            raise ValueError('Package notices require prepared local dependencies')
        directory = Path(url2pathname(uri.path))
        licenses = [p for p in directory.iterdir() if p.is_file() and p.name.casefold() in LICENSE_NAMES]
        if not licenses:
            raise ValueError('Missing prepared Dart package license: ' + package['name'])
        for path in sorted(licenses):
            append('Resolved Dart package ' + package['name'] + '/' + path.name, path.read_bytes())
    return b'\n'.join(parts)
