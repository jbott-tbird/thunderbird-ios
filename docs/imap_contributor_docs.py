#!/usr/bin/env python3
"""Source-only access inventory and declaration-attached contributor notices.

SwiftSyntax examines declaration structure without resolving/building the package.
Compiler symbol graphs remain the authority; build_imap_docs.py checks them later.
"""
from collections import Counter, defaultdict
from pathlib import Path
import json
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / 'Core/Sources/IMAP'
CATALOG = SOURCES / 'IMAP.docc'
GROUPS = ('Public API', 'Internal Implementation', 'Private Implementation Details')


def article_id(file):
    if str(file) == 'Commands/CapabilityCommand.swift':
        return 'CapabilityCommand'
    parts = Path(file).with_suffix('').parts
    return '-'.join(parts) if len(parts) > 1 else 'Client-' + parts[0]


def article_reference(file):
    name = article_id(file)
    return name


def inventory():
    compiler = Path(subprocess.check_output(['xcrun', '--find', 'swift'], text=True).strip())
    host = compiler.parent.parent / 'lib/swift/host'
    with tempfile.TemporaryDirectory(prefix='thunderbird-ios-imap-inventory-') as run:
        result = subprocess.run([
            str(compiler), '-module-cache-path', run, '-I', str(host), '-L', str(host),
            '-lSwiftParser', '-lSwiftSyntax', str(ROOT / 'docs/imap_symbol_inventory.swift'), str(SOURCES),
        ], check=True, capture_output=True, text=True)
    entries = json.loads(result.stdout)
    source_lines = {e['file']: (SOURCES / e['file']).read_text().splitlines() for e in entries}
    for entry in entries:
        entry['opening'] = source_lines[entry['file']][entry['line'] - 1].strip()
    # Extension access describes its added members, not just the extended type.
    for entry in entries:
        if entry['kind'] == 'extension' and not entry['signature'].startswith(('private ', 'fileprivate ')):
            members = [e for e in entries if e['file'] == entry['file'] and e['owner'] == entry['name'] and e['kind'] != 'extension' and entry['line'] < e['line'] <= entry['endLine']]
            if members:
                rank = {'private': 0, 'fileprivate': 1, 'internal': 2, 'package': 3, 'public': 4, 'open': 5}
                entry['access'] = max((e['access'] for e in members), key=rank.get)
    return entries


def group(entry):
    if entry['access'] in ('public', 'open'):
        return GROUPS[0]
    if entry['access'] in ('private', 'fileprivate'):
        return GROUPS[2]
    return GROUPS[1]


def notice(entry):
    access = entry['access']
    kind = entry['kind']
    noun = {
        'func': 'method' if entry['owner'] else 'function',
        'init': 'initializer', 'var': 'property', 'let': 'property',
        'typealias': 'type alias', 'associatedtype': 'associated type',
        'case': 'enum case',
    }.get(kind, kind)
    if access == 'internal':
        text = f'This {noun} is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.'
    elif access == 'private':
        scope = 'the enclosing type and its extensions in the same Swift file' if entry['owner'] else 'this Swift source file'
        text = f'This {noun} is private. It is part of the IMAP implementation and can be used only within {scope}.'
        if kind == 'extension':
            text = 'This extension is not public. It groups IMAP implementation helpers whose default access is limited to this Swift source file.'
    elif access == 'fileprivate':
        text = f'This {noun} is file-private. It is part of the IMAP implementation and can be used only within this Swift source file.'
    else:
        text = ''
    setter = entry.get('setter')
    if setter:
        scope = {'private': 'the enclosing type and its extensions in the same Swift file', 'fileprivate': 'this Swift source file', 'internal': 'the IMAP module'}.get(setter, 'the package')
        if group(entry) == GROUPS[0]:
            text = f'This property is public to read, but its setter is {setter}. Its value can be changed only within {scope}.'
        else:
            text += f' Its setter is {setter}, so its value can be changed only within {scope}.'
    return text


def effective_notice(entry, entries):
    if entry['file'] == 'Commands/CapabilityCommand.swift' and entry['name'] == 'CapabilityCommand':
        return ''
    text = notice(entry)
    if not text or entry.get('setter') or entry['kind'] in ('class', 'struct', 'enum', 'protocol', 'extension'):
        return text
    parents = [parent for parent in entries
               if parent['file'] == entry['file']
               and parent['kind'] in ('class', 'struct', 'enum', 'protocol', 'extension')
               and parent['line'] < entry['line'] <= parent['endLine']]
    if parents:
        parent = max(parents, key=lambda item: item['line'])
        covered = parent['access']
        if parent['kind'] == 'extension' and covered == 'private':
            covered = 'fileprivate'
        if covered == entry['access'] and notice(parent):
            return ''
    return text


def synchronize(entries):
    by_file = defaultdict(list)
    for entry in entries:
        by_file[entry['file']].append(entry)
    for file, members in by_file.items():
        path = SOURCES / file
        lines = path.read_text().splitlines()
        for entry in sorted(members, key=lambda e: e['declarationStart'], reverse=True):
            text = effective_notice(entry, entries)
            start, end = entry['docStart'], entry['declarationStart']
            block = lines[start:end]
            for index, line in enumerate(block):
                if '- Warning: This ' in line:
                    stop = index + 1
                    while stop < len(block) and block[stop].strip() != '///':
                        stop += 1
                    begin = index
                    while begin > 0 and block[begin - 1].strip() == '///':
                        begin -= 1
                    while stop < len(block) and block[stop].strip() == '///':
                        stop += 1
                    del block[begin:stop]
                    break
            indent = lines[end][:len(lines[end]) - len(lines[end].lstrip())]
            if not block:
                block = []
            while block and block[0].strip() == '///':
                block.pop(0)
            if text:
                block = [indent + '/// - Warning: ' + text, indent + '///'] + block
            lines[start:end] = block
        path.write_text('\n'.join(lines) + '\n')


def validate(entries):
    expected = {
        ('IMAPError', 'init(_:)'): ('internal', None),
        ('IMAPError', 'notConnected'): ('public', None),
        ('IMAPClient', 'execute(command:)'): ('private', None),
        ('IMAPClient', 'capabilities'): ('public', 'private'),
        ('Message', 'envelope'): ('public', 'fileprivate'),
    }
    for (owner, name), access in expected.items():
        matches = [e for e in entries if e['owner'] == owner and e['name'] == name]
        if not any((e['access'], e.get('setter')) == access for e in matches):
            raise ValueError(f'Access regression for {owner}/{name}: expected {access}')
    for entry in entries:
        lines = (SOURCES / entry['file']).read_text().splitlines()
        attached = '\n'.join(lines[entry['docStart']:entry['declarationStart']])
        expected = effective_notice(entry, entries)
        if expected and ('- Warning: ' + expected) not in attached:
            raise ValueError(f"Missing or inaccurate access notice: {entry['file']}:{entry['line']}")
        if not expected and '- Warning: This ' in attached:
            raise ValueError(f"Unexpected implementation notice on public declaration: {entry['name']}")


def symbol(entry):
    return '/'.join(filter(None, [entry['owner'], entry['name']]))


def write_navigation(entries):
    folder = CATALOG / 'Contributor'
    folder.mkdir(exist_ok=True)
    slugs = ('PublicAPI', 'InternalImplementation', 'PrivateImplementationDetails')
    counts = Counter(symbol(e) for e in entries if e['kind'] != 'extension')
    local_types = {e['name'] for e in entries if not e['owner'] and e['kind'] in ('struct', 'class', 'enum', 'protocol')}
    landing = ['# ``IMAP``', '', 'Access server mailboxes and messages, and trace the implementation behind the public Swift API.', '', '## Overview', '', 'Start with ``IMAPClient`` for consumer operations. The contributor view also includes internal commands and private transport/state helpers without changing their Swift access levels. Declaration-attached usage and access notices are visible in Documentation Preview. Long walkthroughs live in linked articles and at the bottom of their Swift files.', '', 'The access inventories classify each explicitly written member separately. A public type does not make its unannotated members public. Restricted setters are listed under Private Implementation Details as well as on their readable property.', '', 'See <doc:ContributorWorkflow> for extraction profiles, scope, and validation. Internal extraction omits private/file-private symbols; use the private profile for the full contributor view.', '', '## Topics', '']
    for title, slug in zip(GROUPS, slugs):
        content = ['# ' + title, '', {'Public API': 'Declarations available to ordinary consumers importing `IMAP`.', 'Internal Implementation': 'Commands, handlers, and helpers used inside the module. They are not public API.', 'Private Implementation Details': 'Private and file-private state, helpers, and restricted setters. Choose the private extraction profile to include their symbol pages.'}[title], '', '## Access inventory', '', 'Generated from SwiftSyntax declarations by `python3 docs/generate_imap_companion.py`. Compiler symbol graphs remain authoritative; implicit synthesized members and dependency APIs are outside this source inventory. Extensions are containers; their individual members are classified separately.', '']
        for file in sorted({e['file'] for e in entries}):
            relevant = [e for e in entries if e['file'] == file and (group(e) == title or (title == GROUPS[2] and e.get('setter') in ('private', 'fileprivate')))]
            if not relevant:
                continue
            content += ['### ' + file, '', '| Declaration | Access |', '| --- | --- |']
            for entry in relevant:
                name = symbol(entry)
                # Private references are plain code so the internal profile still resolves.
                # Ambiguous overloads and external extension paths use their exact source spelling.
                linkable = counts[name] == 1 and entry['kind'] != 'extension' and '[' not in name and ', ' not in name and entry['kind'] != 'case' and (not entry['owner'] or entry['owner'].split('/')[0] in local_types) and entry['access'] not in ('private', 'fileprivate')
                target = name
                if entry['kind'] == 'func' and any(e['owner'] == entry['owner'] and e['kind'] == 'case' and e['name'] == entry['name'].split('(')[0] for e in entries):
                    target += '-type.method'
                label = '``' + target + '``' if linkable else '`' + name + '`'
                access = entry['access']
                if entry.get('setter'):
                    access += '; ' + entry['setter'] + '(set)'
                content.append(f'| {label} | `{access}` |')
            content += ['']
        (folder / (slug + '.md')).write_text('\n'.join(content).rstrip() + '\n')
    # Access is the first navigation level; categories are scoped to each access.
    categories = CATALOG / 'Categories'
    categories.mkdir(exist_ok=True)
    for old in ('Commands', 'Enums', 'Extensions', 'Handlers', 'Helpers', 'Models'):
        (categories / ('IMAP' + old + '.md')).unlink(missing_ok=True)

    def category(entry):
        top_owner = entry['owner'].split('/')[0] if entry['owner'] else entry['name']
        if top_owner.endswith('Handler'):
            return 'Handlers'
        parts = Path(entry['file']).parts
        return parts[0] if len(parts) > 1 else 'Client'

    generated = set()
    for title, access_slug in zip(GROUPS, slugs):
        landing += ['- <doc:' + access_slug + '>', '']
        selected = [e for e in entries if group(e) == title or (title == GROUPS[2] and e.get('setter') in ('private', 'fileprivate'))]
        links = []
        for name in sorted({category(e) for e in selected}):
            page_slug = access_slug + name
            generated.add(page_slug + '.md')
            members = [e for e in selected if category(e) == name]
            content = ['# ' + name, '', title + ' symbols in the ' + name + ' category.', '', '## Topics', '', '### Types', '']
            linked = set()
            for e in members:
                path = symbol(e)
                if e['access'] not in ('private', 'fileprivate') and group(e) == title and not e['owner'] and e['kind'] in ('class', 'struct', 'enum', 'protocol', 'typealias') and counts[path] == 1 and '[' not in path and ', ' not in path and (not e['owner'] or e['owner'].split('/')[0] in local_types):
                    if path not in linked:
                        content.append('- ``' + path + '``')
                        linked.add(path)
            if not linked:
                content = content[:-2]
            # Only extension-only files without an owned nominal need category guides.
            guides = []
            for file in sorted({e['file'] for e in members}):
                if not any(e['file'] == file and not e['owner'] and e['kind'] in ('class', 'struct', 'enum', 'protocol', 'typealias') for e in entries):
                    guides.append('- <doc:' + article_reference(file) + '>')
            private_functions = [e for e in members if title == GROUPS[2] and not e['owner'] and e['kind'] == 'func' and e['access'] in ('private', 'fileprivate')]
            if private_functions:
                content += ['', '### Functions', '']
                content += ['- ``' + symbol(e) + '``' for e in private_functions]
            if not linked and not guides and not private_functions:
                (categories / (page_slug + '.md')).unlink(missing_ok=True)
                continue
            links.append('- <doc:' + page_slug + '>')
            if guides:
                content += ['', '### Guides', '', *guides]
            content += ['', '## Access inventory', '', '| Declaration | Access | Source |', '| --- | --- | --- |']
            for e in members:
                access = e['access'] + ('; ' + e['setter'] + '(set)' if e.get('setter') else '')
                content.append('| `' + symbol(e) + '` | `' + access + '` | `' + e['file'] + '` |')
            (categories / (page_slug + '.md')).write_text('\n'.join(content).rstrip() + '\n')
        page = folder / (access_slug + '.md')
        content = page.read_text()
        # Put expandable category links before the detailed access inventory.
        if links:
            content = content.replace('## Access inventory', '## Topics\n\n### Categories\n\n' + '\n'.join(links) + '\n\n## Access inventory', 1)
        page.write_text(content)
    guides_folder = CATALOG / 'SymbolGuides'
    guides_folder.mkdir(exist_ok=True)
    for file in sorted({e['file'] for e in entries}):
        owners = [e for e in entries if e['file'] == file and not e['owner'] and e['kind'] in ('class', 'struct', 'enum', 'protocol', 'typealias') and e['access'] not in ('private', 'fileprivate')]
        if file == 'Commands/CapabilityCommand.swift':
            (guides_folder / 'CapabilityHandler.md').unlink(missing_ok=True)
            continue
        for owner in owners:
            # A documentation extension adds a walkthrough beneath the existing type.
            (guides_folder / (owner['name'] + '.md')).write_text('# ``' + owner['name'] + '``\n\n## Topics\n\n### Walkthrough\n\n- <doc:' + article_reference(file) + '>\n')
    landing += ['### Contributor workflow', '', '- <doc:ContributorWorkflow>', '']
    (CATALOG / 'IMAP.md').write_text('\n'.join(landing))


def connect_articles(entries):
    for path in (CATALOG / 'Articles').glob('*.md'):
        # Match by the exact per-file article convention, not a guessed public facade.
        owners = [e for e in entries if article_id(e['file']) == path.stem and not e['owner'] and e['kind'] in ('class', 'struct', 'enum', 'protocol', 'typealias')]
        if not owners:
            continue
        primary = owners[0]
        text = path.read_text()
        begin = text.index('## Code connection\n') + len('## Code connection\n')
        end = text.index('\n## ', begin)
        symbols = ', '.join('``' + e['name'] + '``' for e in owners if e['access'] not in ('private', 'fileprivate'))
        replacement = f'\nThis walkthrough documents {symbols} in `Core/Sources/IMAP/{primary["file"]}`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.\n'
        path.write_text(text[:begin] + replacement + text[end:])
