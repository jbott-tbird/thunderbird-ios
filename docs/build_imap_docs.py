#!/usr/bin/env python3
"""Check documentation tooling, or explicitly build an IMAP contributor archive.

No build occurs without --build. Run --help for access/driver options.
"""
import argparse
import json
import os
import re
from pathlib import Path
import shlex
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / 'Core/Sources/IMAP/IMAP.docc'
CONFIG = ROOT / 'docs/imap-docs.xcconfig'


def check(access):
    requirements = [
        (['xcrun', 'swift-symbolgraph-extract', '-help'], '-minimum-access-level'),
        (['xcrun', 'swiftc', '-help-hidden'], '-symbol-graph-minimum-access-level'),
        (['swift', 'package', 'dump-symbol-graph', '--help'], '--minimum-access-level'),
        (['xcrun', 'docc', 'convert', '--help'], '--additional-symbol-graph-dir'),
    ]
    for command, flag in requirements:
        result = subprocess.run(command, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        output = result.stdout
        if flag not in output:
            raise RuntimeError(f'The selected toolchain does not support {flag}')
    config = CONFIG.read_text()
    assert 'IMAP_DOCUMENTATION_ACCESS_LEVEL = internal' in config
    assert 'DOCC_MINIMUM_ACCESS_LEVEL = $(CORE_DOCUMENTATION_ACCESS_$(PRODUCT_MODULE_NAME):default=public)' in config
    assert 'OTHER_SWIFT_FLAGS = $(inherited)' in config
    assert 'OTHER_DOCC_FLAGS = $(inherited)' in config
    with tempfile.TemporaryDirectory(prefix='thunderbird-ios-core-doc-settings-') as run:
        environment = dict(os.environ, CORE_DOCUMENTATION_ACCESS_LEVEL=access)
        manifest = json.loads(subprocess.check_output([
            'swift', 'package', '--package-path', str(ROOT / 'Core'), '--scratch-path', run, 'dump-package',
        ], env=environment, text=True))
    modules = [target for target in manifest['targets'] if target['type'] in ('regular', 'executable')]
    for target in modules:
        settings = target.get('settings', [])
        if not any(
            setting.get('condition', {}).get('config') == 'debug'
            and setting.get('kind', {}).get('unsafeFlags', {}).get('_0')
            == ['-symbol-graph-minimum-access-level', access, '-emit-extension-block-symbols']
            for setting in settings
        ):
            raise RuntimeError(f"Core module {target['name']} is missing Debug contributor extraction settings")
    print(f'Checked Debug contributor settings for all {len(modules)} Core modules.')
    print('Toolchain/configuration checks passed; no package or Xcode build performed.')


def verify_graphs(paths, access):
    symbols = [s for path in paths for s in json.loads(path.read_text()).get('symbols', [])]
    for name in ('CapabilityCommand', 'CopyCommand'):
        if not any(s.get('pathComponents') == [name] and s.get('accessLevel') == 'internal' for s in symbols):
            raise RuntimeError(f'Extracted IMAP graph is missing internal {name}')
    private = [s for s in symbols if s.get('accessLevel') in ('private', 'fileprivate')]
    if access == 'private':
        if not any(s.get('pathComponents') == ['IMAPClient', 'execute(command:)'] and s.get('accessLevel') == 'private' for s in symbols):
            raise RuntimeError('Full contributor graph is missing private IMAPClient.execute(command:); executor candidates: ' + repr([(s.get('pathComponents'), s.get('accessLevel')) for s in symbols if any('execute' in part for part in s.get('pathComponents', []))]) + '; private symbol count: ' + str(len(private)))
    elif private:
        raise RuntimeError('Internal extraction unexpectedly contains private/fileprivate symbols')
    print(f'Checked {len(symbols)} IMAP symbols at minimum access {access}.')


def verify_archive(archive):
    """A graph alone cannot prove DocC retained pages, links, or filter entries."""
    data = archive / 'data/documentation/imap'
    command_url = '/documentation/imap/capabilitycommand'
    page = data / 'capabilitycommand.json'
    if not page.exists():
        raise RuntimeError('DocC archive is missing the CapabilityCommand symbol page')
    article = json.loads((data / 'commands-capabilitycommand.json').read_text())
    if not any(ref.get('url', '').lower() == command_url for ref in article.get('references', {}).values()):
        raise RuntimeError('CapabilityCommand walkthrough has no resolved link to its command symbol')
    index = json.loads((archive / 'index/index.json').read_text())

    def indexed(value):
        if isinstance(value, dict):
            return value.get('path', '').lower() == command_url or any(indexed(v) for v in value.values())
        if isinstance(value, list):
            return any(indexed(v) for v in value)
        return False

    if not indexed(index):
        raise RuntimeError('Documentation navigator/filter is missing CapabilityCommand')
    print('Checked CapabilityCommand symbol page, walkthrough link, and navigator entry.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--driver', choices=('xcode', 'swiftpm'), default='xcode')
    parser.add_argument('--access', choices=('internal', 'private'), default='private')
    parser.add_argument('--build', action='store_true', help='Explicitly build documentation and its Swift dependencies')
    parser.add_argument('--output', type=Path, help='New archive destination; required with --build')
    args = parser.parse_args()
    check(args.access)
    if not args.build:
        print(f'Ready: {args.driver}, minimum access {args.access}. Use --build --output PATH to build.')
        return
    if not args.output:
        parser.error('--build requires --output')
    output = args.output.expanduser().resolve()
    if output.exists():
        parser.error(f'Output already exists: {output}')
    with tempfile.TemporaryDirectory(prefix='thunderbird-ios-imap-docs-') as directory:
        run = Path(directory)
        log = run / 'documentation.log'

        def execute(command, cwd=ROOT):
            print(shlex.join(map(str, command)), flush=True)
            with log.open('a') as stream:
                environment = dict(os.environ, CORE_DOCUMENTATION_ACCESS_LEVEL=args.access)
                result = subprocess.run(list(map(str, command)), cwd=cwd, env=environment, stdout=stream, stderr=subprocess.STDOUT)
            if result.returncode:
                # Record diagnostics before TemporaryDirectory removes run-owned artifacts.
                diagnostic_dir = output.parent / (output.stem + '-diagnostics')
                diagnostic_dir.mkdir(parents=True, exist_ok=True)
                shutil.copy2(log, diagnostic_dir / 'documentation.log')
                print(f'Retained build diagnostics: {diagnostic_dir}', flush=True)
                print('\n'.join(line for line in log.read_text().splitlines() if 'error:' in line or 'Stack dump:' in line or 'signal ' in line))
                print(log.read_text()[-5000:])
                raise RuntimeError(f'Documentation command exited {result.returncode}')

        if args.driver == 'xcode':
            profile = run / f'imap-{args.access}.xcconfig'
            profile.write_text(CONFIG.read_text().replace('IMAP_DOCUMENTATION_ACCESS_LEVEL = internal', f'IMAP_DOCUMENTATION_ACCESS_LEVEL = {args.access}'))
            derived = run / 'DerivedData'
            execute(['xcodebuild', 'docbuild', '-scheme', 'IMAP', '-destination', 'generic/platform=macOS',
                     '-xcconfig', profile, '-derivedDataPath', derived,
                     'OTHER_DOCC_FLAGS=', f'ARCHS={os.uname().machine}'], cwd=ROOT / 'Core')
            graphs = list(derived.rglob('IMAP*.symbols.json'))
        else:
            scratch = run / 'swiftpm'
            # SwiftPM passes --minimum-access-level through to swift-symbolgraph-extract's
            # -minimum-access-level. No DocC plugin dependency or manifest change needed.
            execute(['swift', 'package', '--package-path', ROOT / 'Core', '--scratch-path', scratch,
                     'dump-symbol-graph', '--minimum-access-level', args.access, '--emit-extension-block-symbols'])
            graphs = list(scratch.rglob('IMAP*.symbols.json'))
        # Xcode may also document dependency targets. Validate only IMAP strictly.
        graph_dir = run / 'imap-graphs'
        graph_dir.mkdir()
        for index, graph in enumerate(graphs):
            destination = graph_dir / str(index) / graph.name
            destination.parent.mkdir()
            shutil.copy2(graph, destination)
        catalog = CATALOG
        if args.access == 'internal':
            # Keep private-only curation out of the internal profile's strict conversion.
            catalog = run / 'IMAP.docc'
            shutil.copytree(CATALOG, catalog)
            for page in (catalog / 'Categories').glob('PrivateImplementationDetails*.md'):
                text = re.sub(r'^### Functions\n.*?(?=^## |\Z)', '', page.read_text(), flags=re.M | re.S)
                topics = re.search(r'^## Topics\n(.*?)(?=^## |\Z)', text, re.M | re.S)
                if topics and not re.search(r'^- (?:``|<doc:)', topics[1], re.M):
                    text = text[:topics.start()] + text[topics.end():]
                page.write_text(text)
        archive = run / 'IMAP.doccarchive'
        execute(['xcrun', 'docc', 'convert', catalog, '--additional-symbol-graph-dir', graph_dir,
                 '--output-path', archive, '--warnings-as-errors', '--emit-lmdb-index',
                 '--fallback-display-name', 'IMAP', '--fallback-bundle-identifier', 'org.thunderbird.IMAP'])
        try:
            verify_graphs(graphs, args.access)
            verify_archive(archive)
        except RuntimeError:
            diagnostic_dir = output.parent / (output.stem + '-diagnostics')
            diagnostic_dir.mkdir(parents=True, exist_ok=True)
            shutil.copy2(log, diagnostic_dir / 'documentation.log')
            shutil.copytree(graph_dir, diagnostic_dir / 'graphs', dirs_exist_ok=True)
            print(f'Retained extraction diagnostics for investigation: {diagnostic_dir}', flush=True)
            raise
        output.parent.mkdir(parents=True, exist_ok=True)
        shutil.copytree(archive, output)
        print(f'Archive: {output}')
    print('Removed run-owned derived data, scratch graphs, and logs.')


if __name__ == '__main__':
    main()
