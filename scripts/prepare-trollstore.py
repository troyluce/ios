#!/usr/bin/env python3
"""Embed and verify Kettu's capabilities before TrollStore re-signs the bundle."""
import argparse
import json
import pathlib
import plistlib
import re
import struct
import subprocess
import tempfile
import urllib.request

BUNDLE_ID = 'sh.kettu.ios'
GROUP = 'group.sh.kettu.ios'
TARGETS = {'sh.kettu.ios': 'Kettu', 'sh.kettu.ios.widgets': 'KettuWidgets',
           'sh.kettu.ios.notifications': 'KettuNotifications', 'sh.kettu.ios.share': 'KettuShare'}


def signed_entitlements(binary):
    data = binary.read_bytes()
    if data[:4] != b'\xcf\xfa\xed\xfe':
        raise ValueError(f'Expected an arm64 Mach-O: {binary.name}')
    offset = 32
    for _ in range(struct.unpack_from('<I', data, 16)[0]):
        command, length = struct.unpack_from('<II', data, offset)
        if command == 0x1d:
            start, size = struct.unpack_from('<II', data, offset + 8)
            blob = data[start:start + size]
            if len(blob) < 12:
                raise ValueError('Truncated code signature')
            magic, _, count = struct.unpack_from('>III', blob)
            if magic != 0xfade0cc0:
                raise ValueError('Unexpected signature format')
            for index in range(count):
                _, at = struct.unpack_from('>II', blob, 12 + index * 8)
                kind, end = struct.unpack_from('>II', blob, at)
                if kind == 0xfade7171:
                    return plistlib.loads(blob[at + 8:at + end])
        offset += length
    return {}


def prefix_from_association(document):
    candidates = set()
    for detail in document.get('applinks', {}).get('details', []):
        identifiers = detail.get('appIDs', []) + ([detail['appID']] if 'appID' in detail else [])
        for identifier in identifiers:
            if identifier.endswith('.' + BUNDLE_ID):
                prefix = identifier[:-len(BUNDLE_ID)]
                if re.fullmatch(r'[A-Z0-9]{10}\.', prefix):
                    candidates.add(prefix)
    if len(candidates) != 1:
        raise ValueError('Could not identify one official application identifier prefix')
    return candidates.pop()


def official_prefix():
    # Resolve public app identity at build time; keep Apple team identifiers out of source control.
    url = 'https://app-site-association.cdn-apple.com/a/v1/kettu.sh'
    with urllib.request.urlopen(url, timeout=30) as response:
        return prefix_from_association(json.load(response))


def bundles(app):
    found = {}
    for bundle in [*sorted((app / 'PlugIns').glob('*.appex')), app]:
        info = plistlib.loads((bundle / 'Info.plist').read_bytes())
        identifier = info['CFBundleIdentifier']
        if identifier not in TARGETS:
            raise ValueError(f'Unexpected bundle: {identifier}')
        binary = bundle / info['CFBundleExecutable']
        if not binary.is_file():
            raise ValueError(f'Missing executable: {identifier}')
        found[identifier] = (bundle, binary)
    if found.keys() != TARGETS.keys():
        raise ValueError('The app must contain its widget, notification and share extensions')
    return found


def verify(app, prefix=None):
    for identifier, (_, binary) in bundles(app).items():
        entitlements = signed_entitlements(binary)
        if not entitlements:
            raise ValueError(f'{identifier}: missing signed entitlements')
        if prefix is None:
            app_id = entitlements.get('application-identifier', '')
            prefix = app_id[:-len(identifier)] if app_id.endswith(identifier) else ''
        if not re.fullmatch(r'[A-Z0-9]{10}\.', prefix):
            raise ValueError('Invalid application identifier prefix')
        assert entitlements.get('application-identifier') == prefix + identifier, identifier
        assert GROUP in entitlements.get('com.apple.security.application-groups', []), identifier
        assert '$(' not in plistlib.dumps(entitlements).decode(), identifier
        if identifier != 'sh.kettu.ios.share':
            assert prefix + BUNDLE_ID in entitlements.get('keychain-access-groups', []), identifier
        if identifier == BUNDLE_ID:
            assert entitlements.get('aps-environment') == 'production', identifier
            assert entitlements.get('com.apple.developer.usernotifications.time-sensitive') is True
        print(f'PASS: {identifier} signed capabilities')


def prepare(app, sources, prefix, ldid=None):
    with tempfile.TemporaryDirectory(prefix='kettu-entitlements-') as temporary:
        for identifier, (bundle, binary) in bundles(app).items():
            target = TARGETS[identifier]
            source = sources / target / (target + '.entitlements')
            entitlements = plistlib.loads(source.read_bytes())
            entitlements['application-identifier'] = prefix + identifier
            entitlements['com.apple.developer.team-identifier'] = prefix[:-1]
            if 'keychain-access-groups' in entitlements:
                entitlements['keychain-access-groups'] = [
                    value.replace('$(AppIdentifierPrefix)', prefix)
                    for value in entitlements['keychain-access-groups']]
                # Preserve access to pairing keys created by TrollStore's unsigned-app fallback.
                entitlements['keychain-access-groups'].append('TROLLTROLL.*')
            if identifier == BUNDLE_ID:
                # No embedded development profile: PushEnvironment.current selects production.
                entitlements['aps-environment'] = 'production'
            path = pathlib.Path(temporary) / (target + '.plist')
            path.write_bytes(plistlib.dumps(entitlements))
            if ldid:
                command = [str(ldid), '-S' + str(path), str(binary)]
            else:
                command = ['codesign', '--force', '--sign', '-', '--generate-entitlement-der',
                           '--entitlements', str(path), str(bundle)]
            result = subprocess.run(command, capture_output=True, text=True)
            if result.returncode:
                raise RuntimeError(f'Could not sign {target}: {result.stderr.strip()}')
    verify(app, prefix)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('app', type=pathlib.Path)
    parser.add_argument('--sources', type=pathlib.Path, default=pathlib.Path(__file__).resolve().parents[1])
    parser.add_argument('--verify-only', action='store_true')
    parser.add_argument('--app-id-prefix-file', type=pathlib.Path)
    parser.add_argument('--ldid', type=pathlib.Path)
    args = parser.parse_args()
    if args.verify_only:
        verify(args.app)
    else:
        prefix = args.app_id_prefix_file.read_text().strip() if args.app_id_prefix_file else official_prefix()
        if not re.fullmatch(r'[A-Z0-9]{10}\.', prefix):
            raise ValueError('Invalid application identifier prefix')
        prepare(args.app, args.sources, prefix, args.ldid)


if __name__ == '__main__':
    main()
