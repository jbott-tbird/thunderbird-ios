#!/usr/bin/env python3
"""Synchronize declaration-attached walkthroughs and render the IMAP companion.

Run from any directory: python3 /path/to/repository/docs/generate_imap_companion.py
The generated HTML opens directly from disk; no server or Swift build is needed.
"""

from html import escape
from pathlib import Path
import re
import textwrap
import sys

# Keep source-only generation free of repository-local Python cache artifacts.
sys.dont_write_bytecode = True
import imap_contributor_docs as contributors


ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / "Core/Sources/IMAP"
OUTPUT = ROOT / "docs/imap/index.html"
CATALOG = SOURCES / "IMAP.docc"
TYPE = re.compile(r"^(?:(?:public|private|final)\s+)*(?:class|struct|enum|protocol|extension)\b")
SYMBOL_TOPICS = {}


def topic_id(path):
    return "-".join(path.with_suffix("").parts).lower()


def article_path(path):
    if path.as_posix() == "Commands/CapabilityCommand.swift":
        return CATALOG / "SymbolGuides/CapabilityCommand.md"
    return CATALOG / "Articles" / (contributors.article_id(path) + ".md")


GENERATED_WALKTHROUGH = re.compile(
    r"^/// @Comment \{\n/// BEGIN GENERATED IMAP WALKTHROUGH: [^\n]+\n/// \}\n"
    r".*?^/// @Comment \{\n/// END GENERATED IMAP WALKTHROUGH\n/// \}\n?",
    re.M | re.S,
)


def walkthrough_body(article_content):
    """Omit the article's title, navigation, and duplicate references in source previews."""
    connection = article_content.index("\n## Code connection\n")
    body_start = article_content.index("\n## ", connection + len("\n## Code connection\n"))
    body = article_content[body_start:].strip()
    if "\n## References\n" in body:
        body = body.rsplit("\n## References\n", 1)[0].rstrip()
    if body.startswith("## Swift usage\n"):
        body = body[body.index("\n## Walkthrough\n"):].strip()
    return body


def usage_first(source, article_content):
    """Keep each declaration's usage first, followed by its preserved purpose/docs."""
    lines = source.splitlines()
    edits = []
    for index, line in enumerate(lines):
        if not TYPE.match(line.strip()):
            continue
        start = index - 1
        while start >= 0 and not lines[start].strip():
            start -= 1
        while start >= 0 and lines[start].lstrip().startswith("///"):
            start -= 1
        start += 1
        docs = "\n".join(re.sub(r"^\s*/// ?", "", item) for item in lines[start:index])
        notices = re.findall(r"^- Warning: This [^\n]+", docs, re.M)
        docs = re.sub(r"^- Warning: This [^\n]+\n?", "", docs, flags=re.M).strip()
        usage = re.search(r"^## Swift usage\n.*?(?=^## |\Z)", docs, re.M | re.S)
        inherited = re.search(r"^## Swift usage\n.*?(?=^## |\Z)", article_content, re.M | re.S)
        if usage:
            example = usage[0].strip()
            remainder = (docs[:usage.start()] + docs[usage.end():]).strip()
            declaration = re.search(r"\b(?:struct|class|enum|protocol) (\w+)", line)
            if inherited and declaration and article_content.startswith(f"# {declaration[1]} walkthrough\n"):
                example = inherited[0].strip()
        else:
            # COPY/UID COPY originally obtained usage from the generated walkthrough.
            if not inherited:
                raise ValueError(f"Missing usage example for {line.strip()}")
            example = inherited[0].strip()
            remainder = docs.strip()
        remainder = remainder.removeprefix("## Purpose\n").strip()
        updated = ("\n\n".join(notices) + "\n\n" if notices else "") + example + "\n\n## Purpose\n\n" + remainder
        indent = line[:len(line) - len(line.lstrip())]
        formatted = []
        fenced = False
        for text in updated.splitlines():
            if text.startswith("```"):
                fenced = not fenced
            if fenced or not text.strip() or text.startswith(("```", "#", "- Warning:")):
                formatted.append(text)
            else:
                formatted.extend(textwrap.wrap(text, width=100, break_long_words=False, break_on_hyphens=False))
        block = [indent + "///" + (" " + text if text else "") for text in formatted]
        edits.append((start, index, block))
    for start, end, block in reversed(edits):
        lines[start:end] = block
    return "\n".join(lines) + "\n"


def synchronize_walkthrough(path, article):
    """Keep the article-derived walkthrough at the end of the Swift file."""
    if path.relative_to(SOURCES).as_posix() == 'Commands/CapabilityCommand.swift':
        return
    source = path.read_text()
    body = walkthrough_body(article.read_text())
    formatted = []
    fenced = False
    for line in body.splitlines():
        if line.startswith("```"):
            fenced = not fenced
        if not line.strip() or fenced or line.startswith(("```", "#")):
            formatted.append(line)
        else:
            formatted.extend(textwrap.wrap(line, width=100, break_long_words=False, break_on_hyphens=False))
    lines = [
        "@Comment {", f"BEGIN GENERATED IMAP WALKTHROUGH: {article.stem}", "}", "",
        *formatted, "", "@Comment {", "END GENERATED IMAP WALKTHROUGH", "}",
    ]
    block = "\n".join("///" + (" " + line if line else "") for line in lines) + "\n"
    if GENERATED_WALKTHROUGH.search(source):
        updated, count = GENERATED_WALKTHROUGH.subn("", source)
    else:
        link = re.compile(
            r"^/// ## See Also\n///\n/// - <doc:" + re.escape(article.stem) + r">\n",
            re.M,
        )
        updated, count = link.subn("", source)
    if count != 1:
        raise ValueError(f"Expected one walkthrough location in {path}; found {count}")
    updated = usage_first(updated, article.read_text())
    # File-end walkthroughs are intentionally detached from symbol documentation.
    # Keep short usage/contracts attached and the canonical long explanation here.
    updated = updated.rstrip() + "\n\n" + block
    executable = lambda text: [line for line in text.splitlines() if line.strip() and not line.lstrip().startswith("//")]
    if executable(source) != executable(updated):
        raise ValueError(f"Walkthrough synchronization changed executable source: {path}")
    if updated != source:
        path.write_text(updated)


def validate_usage_examples(path):
    """Require a declaration-owned Swift example, including for secondary/nested types."""
    docs = []
    count = 0
    for line in path.read_text().splitlines():
        if not line.strip():
            continue
        if line.lstrip().startswith("///"):
            docs.append(re.sub(r"^\s*/// ?", "", line))
            continue
        if TYPE.match(line.strip()):
            if path.name == "CapabilityCommand.swift" and line.strip().startswith("struct CapabilityCommand:"):
                docs = []
                continue
            text = "\n".join(docs)
            content = re.sub(r"^- Warning: This [^\n]+\n*", "", text)
            if not content.startswith("## Swift usage\n"):
                raise ValueError(f"Swift usage must follow the access notice in {path}: {line.strip()}")
            usage = text.split("## Swift usage", 1)[1]
            if not re.search(r"```swift\n.+?\n```", usage, re.S):
                raise ValueError(f"Missing Swift usage listing in {path}: {line.strip()}")
            count += 1
        docs = []
    return count


def inline(text):
    """Render the small inline Markdown subset used in project DocC comments safely."""
    pattern = re.compile(r"<doc:(?P<article>[^>]+)>|\[(?P<label>[^\]]+)\]\((?P<url>[^)]+)\)|``(?P<symbol>[^`]+)``|`(?P<code>[^`]+)`")
    output, position = [], 0
    for match in pattern.finditer(text):
        output.append(escape(text[position:match.start()]))
        if match["article"]:
            name = match["article"]
            destination = "start" if name == "IMAP" else "imapclient" if name == "Client-IMAPClient" else "commands-capabilitycommand" if name == "CapabilityCommand" else name.lower()
            label = "IMAP walkthroughs" if name == "IMAP" else name.split("-")[-1] + " walkthrough"
            output.append(f'<a href="#{escape(destination, quote=True)}">{escape(label)}</a>')
        elif match["label"]:
            url = match["url"]
            if url.startswith("https://"):
                output.append(f'<a href="{escape(url, quote=True)}">{escape(match["label"])}</a>')
            else:
                output.append(escape(match["label"]))
        else:
            rendered = f"<code>{escape(match['symbol'] or match['code'])}</code>"
            symbol = match["symbol"]
            destination = SYMBOL_TOPICS.get(symbol.split("/")[0]) if symbol else None
            output.append(f'<a href="#{destination}">{rendered}</a>' if destination else rendered)
        position = match.end()
    output.append(escape(text[position:]))
    return "".join(output)


def prose(lines, heading_offset=2):
    """Render paragraphs, headings, simple lists, and fenced examples."""
    output, paragraph, listing = [], [], False
    code = None
    language = "text"

    def flush():
        nonlocal listing
        if paragraph:
            output.append(f'<p>{inline(" ".join(paragraph))}</p>')
            paragraph.clear()
        if listing:
            output.append("</ul>")
            listing = False

    for line in [*lines, ""]:
        if line.startswith("```"):
            flush()
            if code is None:
                code = []
                language = line[3:].strip() or "text"
            else:
                output.append(transcript(code, language))
                code = None
        elif code is not None:
            code.append(line)
        elif not line.strip():
            flush()
        elif line.startswith("#"):
            flush()
            level = min(6, max(3, len(line) - len(line.lstrip("#")) + heading_offset))
            output.append(f'<h{level}>{inline(line.lstrip("# "))}</h{level}>')
        elif line.lstrip().startswith("- Warning: "):
            flush()
            output.append('<aside class="warning"><strong>Warning</strong><p>' + inline(line.strip()[11:]) + '</p></aside>')
        elif line.lstrip().startswith("- "):
            if paragraph:
                flush()
            if not listing:
                output.append("<ul>")
                listing = True
            output.append(f"<li>{inline(line.lstrip()[2:])}</li>")
        else:
            if listing:
                output.append("</ul>")
                listing = False
            paragraph.append(line.strip())
    if code is not None:
        raise ValueError("Unclosed DocC code fence")
    return "\n".join(output)


def transcript(lines, language="text"):
    rendered = []
    for line in lines:
        direction = "client" if line.startswith("C:") else "server" if line.startswith("S:") else ""
        rendered.append(f'<span class="wire-line {direction}">{escape(line)}</span>')
    label = {"swift": "Swift", "imap": "IMAP", "text": "Text"}.get(language, language)
    return '<div class="transcript"><span class="code-language">' + escape(label) + '</span><pre><code class="language-' + escape(language, quote=True) + '">' + "\n".join(rendered) + '</code></pre><button class="copy-wire" type="button" aria-label="Copy code example">Copy</button></div>'


def examples(lines):
    """Examples explicitly place fenced inputs before their explanatory prose."""
    return prose(lines, heading_offset=1)


def extract(source):
    """Return declaration-attached DocC; walkthroughs live in the DocC catalog."""
    # Walkthroughs render inline in Documentation Preview; the companion displays
    # the canonical article once in its dedicated examples section.
    source = GENERATED_WALKTHROUGH.sub("", source)
    declarations, pending = [], []
    for line in source.splitlines():
        if line.lstrip().startswith("///"):
            pending.append(re.sub(r"^\s*/// ?", "", line))
        elif pending:
            if not line.strip():
                continue
            if line.strip() and not line.lstrip().startswith("//"):
                # Backlinks belong in source, not inside generated prose.
                docs = [text for text in pending if not text.startswith("Companion guide:")]
                while docs and not docs[-1].strip():
                    docs.pop()
                declarations.append((line.strip(), docs))
            pending = []
    return declarations


def abstract(docs):
    """Keep the original abstract as the topic summary after usage moves above it."""
    if "## Purpose" in docs:
        docs = docs[docs.index("## Purpose") + 1:]
    return next(line for line in docs if line.strip() and not line.startswith(("#", "- Warning:")))


def wire_before_construction(source):
    """Show representative wire exchanges before constructing their Swift command."""
    lines = source.splitlines()
    edits = []
    opening = None
    for index, line in enumerate(lines):
        text = re.sub(r"^[ \t]*/// ?", "", line)
        if text == "```swift":
            opening = index
        elif text == "```" and opening is not None:
            body = lines[opening + 1:index]
            wire = next((i for i, item in enumerate(body) if "// Representative IMAP exchange;" in item), None)
            command = next((i for i, item in enumerate(body) if re.search(r"\blet command =", item)), None)
            if wire is not None and command is not None and command < wire:
                end = wire
                while end < len(body) and re.sub(r"^[ \t]*/// ?", "", body[end]).startswith("//"):
                    end += 1
                block = body[wire:end]
                blank = re.match(r"^[ \t]*///", body[wire])
                separator = blank[0] if blank else ""
                if end < len(body) and not re.sub(r"^[ \t]*/// ?", "", body[end]).strip():
                    end += 1
                del body[wire:end]
                body[command:command] = [*block, separator]
            # Separate protocol-example comments from preceding setup/comments.
            for wire_index in reversed([i for i, item in enumerate(body) if "// Representative IMAP" in item]):
                if wire_index and re.sub(r"^[ \t]*/// ?", "", body[wire_index - 1]).strip():
                    prefix = re.match(r"^[ \t]*///", body[wire_index])
                    body.insert(wire_index, prefix[0] if prefix else "")
            if body != lines[opening + 1:index]:
                edits.append((opening + 1, index, body))
            opening = None
    for start, end, body in reversed(edits):
        lines[start:end] = body
    return "\n".join(lines) + "\n"


def render():
    for path in [*sorted(SOURCES.rglob("*.swift")), *sorted((CATALOG / "Articles").glob("*.md"))]:
        source = path.read_text()
        updated = wire_before_construction(source)
        if updated != source:
            path.write_text(updated)
    # Blank source lines between DocC blocks can detach the usage/abstract from
    # the access notice and declaration after manual moves. Rejoin those blocks.
    for path in sorted(SOURCES.rglob("*.swift")):
        source = path.read_text()
        normalized = re.sub(r"(^[ \t]*///[^\n]*\n)\n+(?=[ \t]*///)", r"\1", source, flags=re.M)
        def deduplicate(match):
            seen = set()
            lines = []
            for line in match[0].splitlines():
                if "- Warning: This " in line:
                    if line.strip() in seen:
                        continue
                    seen.add(line.strip())
                lines.append(line)
            return "\n".join(lines) + "\n"
        normalized = re.sub(r"(?:^[ \t]*///[^\n]*\n)+", deduplicate, normalized, flags=re.M)
        if normalized != source:
            path.write_text(normalized)
    # Remove name-only placeholders; the declaration already supplies the name.
    for path in sorted(SOURCES.rglob("*.swift")):
        source = path.read_text()
        source = re.sub(r"^[ \t]*/// [A-Za-z_][A-Za-z0-9_]*\.\n", "", source, flags=re.M)
        path.write_text(source)
    access_entries = contributors.inventory()
    contributors.synchronize(access_entries)
    # Synchronizing notices changes source lines, so refresh before rendering/navigation.
    access_entries = contributors.inventory()
    contributors.validate(access_entries)
    contributors.write_navigation(access_entries)
    contributors.connect_articles(access_entries)
    entries, navigation, articles = [], [], []
    source_files = sorted(SOURCES.rglob("*.swift"))
    SYMBOL_TOPICS.clear()
    for path in source_files:
        for name in re.findall(r"^(?:(?:public|private|final|internal)\s+)*(?:class|struct|enum|protocol|typealias) (\w+)", path.read_text(), re.M):
            SYMBOL_TOPICS[name] = topic_id(path.relative_to(SOURCES))
    expected_articles = {article_path(p.relative_to(SOURCES)) for p in source_files}
    if set((CATALOG / "Articles").glob("*.md")) != {p for p in expected_articles if p.parent.name == "Articles"}:
        raise ValueError("The DocC catalog must have exactly one walkthrough article for each IMAP Swift file")
    usage_count = 0
    for path in source_files:
        synchronize_walkthrough(path, article_path(path.relative_to(SOURCES)))
        usage_count += validate_usage_examples(path)
    for path in source_files:
        relative = path.relative_to(SOURCES)
        identifier = topic_id(relative)
        category = relative.parts[0] if len(relative.parts) > 1 else "Client"
        source = path.read_text()
        # Keep one source line between documentation and executable declarations.
        source = re.sub(r"(^[ \t]*///[^\n]*\n)\n*(?=[ \t]*[^\s/])", r"\1\n", source, flags=re.M)
        path.write_text(source)
        declarations = extract(source)
        article = article_path(relative)
        article_content = article.read_text()
        if not article_content.startswith("# "):
            raise ValueError(f"DocC article must begin with a title: {article}")
        tail = article_content.splitlines()[2:]
        summary = next(abstract(docs) for _, docs in declarations if docs)
        entries.append((identifier, category, path.stem, summary))
        navigation.append(f'<li data-category="{category}"><a href="#{identifier}" data-topic="{identifier}"><span>{escape(path.stem)}</span><small>{escape(category)}</small></a></li>')
        types = [(signature, docs) for signature, docs in declarations if TYPE.match(signature)]
        # Aliases describe the public boundary in several extension files.
        aliases = [(signature, docs) for signature, docs in declarations if "typealias" in signature and signature.startswith("public ")]
        overview = []
        for signature, docs in [*aliases, *types]:
            overview.append(f'<section class="declaration"><h3><code>{escape(signature.removesuffix(" {"))}</code></h3>{prose(docs)}</section>')
        api = []
        for signature, docs in declarations:
            if (signature, docs) in types or (signature, docs) in aliases:
                continue
            member = next((e for e in access_entries if e['file'] == relative.as_posix() and e['opening'] == signature), None)
            access_label = contributors.group(member) + ' · ' + member['access'] if member else 'See declaration access notice'
            api.append(f'<p class="access-label">{escape(access_label)}</p>')
            api.append(f'<details class="api-item"><summary><code>{escape(signature.removesuffix(" {"))}</code></summary>{prose(docs)}</details>')
        references = sorted(set(re.findall(r"\[([^\]]+)\]\((https://[^)]+)\)", source + "\n" + article_content)))
        reference_html = "".join(f'<li><a href="{escape(url, quote=True)}">{escape(label)}</a></li>' for label, url in references)
        source_path = path.relative_to(ROOT).as_posix()
        articles.append(f'''<article class="topic" id="{identifier}" data-category="{category}">
<div class="topic-heading"><span class="eyebrow">{category}</span><h2 tabindex="-1">{escape(path.stem)}</h2><p class="source-path">{source_path}</p></div>
<nav class="article-nav" aria-label="Topic sections"><a href="#{identifier}-overview">Purpose &amp; usage</a><a href="#{identifier}-examples">Walkthrough</a><a href="#{identifier}-api">API comments</a><a href="#{identifier}-references">References</a><a href="#{identifier}-source">Swift source</a><button class="copy-link" type="button">Copy topic URL</button></nav>
<section id="{identifier}-overview"><h2>Purpose &amp; usage</h2>{''.join(overview)}</section>
<section id="{identifier}-examples"><h2>Walkthrough</h2><p><a href="../../{article.relative_to(ROOT).as_posix()}">Read the DocC article source</a></p>{examples(tail)}</section>
<section id="{identifier}-api"><h2>API comments</h2><p>Expand a declaration for its documented contract. Multiline signatures are shown by their opening line.</p>{''.join(api)}</section>
<section id="{identifier}-references"><h2>Standards &amp; API references</h2><ul>{reference_html or '<li>No external reference is declared in this file.</li>'}</ul></section>
<section id="{identifier}-source"><h2>Swift source</h2><p><a href="../../{source_path}">Open the Swift file in this checkout</a></p><details class="source-code"><summary>Read the full Swift file</summary><pre><code>{escape(source)}</code></pre></details></section>
</article>''')

    access_navigation = []
    for access_group in contributors.GROUPS:
        rows = []
        for e in access_entries:
            if contributors.group(e) != access_group and not (access_group == contributors.GROUPS[2] and e.get('setter') in ('private', 'fileprivate')):
                continue
            destination = topic_id(Path(e['file']))
            setter = '; ' + e['setter'] + '(set)' if e.get('setter') else ''
            rows.append(f'<li><a href="#{destination}"><code>{escape(contributors.symbol(e))}</code></a> <small>{escape(e["access"] + setter)}</small></li>')
        access_navigation.append(f'<details class="access-group"><summary>{escape(access_group)}</summary><ul>{"".join(rows)}</ul></details>')
    cards = []
    for identifier, category, title, summary in entries:
        cards.append(f'<a class="nav-card" href="#{identifier}"><span class="nc-label">{category}</span><div class="nc-title">{escape(title)}</div><p class="nc-desc">{inline(summary)}</p></a>')
    workflow = prose((CATALOG / "Contributor/ContributorWorkflow.md").read_text().splitlines()[2:])
    document = f'''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>IMAP companion · Thunderbird iOS</title><meta name="description" content="A beginner-friendly companion to all 45 IMAP source files: syntax, transcripts, API comments, and RFC references.">
<link rel="stylesheet" href="../assets/docs.css"><link rel="stylesheet" href="../assets/imap-companion.css"><script defer src="../assets/imap-companion.js"></script></head>
<body><a class="skip-link" href="#main">Skip to content</a><header class="companion-header"><a class="brand" href="../index.html">Thunderbird <span>iOS docs</span></a><a href="#start" class="companion-title">IMAP companion</a><button id="menu-toggle" type="button" aria-controls="topic-sidebar" aria-expanded="false">Browse topics</button><button id="theme-toggle" type="button" aria-label="Switch color theme">Theme</button></header>
<div class="companion-layout"><aside id="topic-sidebar" aria-label="IMAP topics"><label for="topic-search">Find a topic or phrase</label><input id="topic-search" type="search" placeholder="COPY, UID, unread, 2:3…" autocomplete="off"><label for="category-filter">Category</label><select id="category-filter"><option value="">All topics</option>{''.join(f'<option>{category}</option>' for category in sorted(set(entry[1] for entry in entries)))}</select><p id="search-status" role="status" aria-live="polite">45 topics</p><a class="start-link" href="#start">Start here · IMAP basics</a><ul class="topic-list">{''.join(navigation)}</ul><p id="no-results" hidden>No matching topics. Try another phrase or category.</p><p class="sidebar-note">Search includes explanations, syntax, examples, and API comments.</p><a href="../index.html">← Architecture documentation</a></aside>
<main id="main"><section id="start"><span class="eyebrow">Learn the protocol through the code</span><h1>IMAP, one conversation at a time.</h1><p class="lead">Explore the commands and responses behind Thunderbird's mail engine. Each topic connects plain-English explanations to real Swift types and the standards they use.</p>
<div class="start-facts"><div><strong>45</strong><span>source files</span></div><div><strong>C → S</strong><span>annotated conversations</span></div><div><strong>RFC ↗</strong><span>primary references</span></div></div>
<section class="primer"><h2>A quick reading guide</h2><p>A <strong>mailbox</strong> is a server message container, usually displayed as a folder. <code>SELECT "INBOX"</code> opens the working mailbox; later message commands use that context.</p><div class="primer-grid"><div><h3>Positions and identities</h3><p><code>2:3</code> means positions 2 and 3; <code>2:5</code> includes 2, 3, 4, and 5. Sequence positions can shift. A UID identifies a message within its mailbox and UIDVALIDITY.</p></div><div><h3>Following the conversation</h3><p><code>C:</code> and <code>S:</code> label direction, not transmitted bytes. <code>A001</code> is a request tag echoed in completion. <code>OK</code> confirms success; a leading <code>*</code> marks untagged data.</p></div></div><p><a class="primary-link" href="#commands-copycommand">Walk through COPY →</a> <a href="#extensions-sequencenumber">Understand sequence numbers →</a></p></section>
<h2>Access navigation</h2><p>Each declaration is classified separately. Restricted setters also appear under Private Implementation Details.</p>{"".join(access_navigation)}<h2>Browse the source</h2><p>Pick a topic below or search every explanation from the sidebar. Links retain their topic and section so you can bookmark or share them.</p><div class="topic-grid">{''.join(cards)}</div><div class="maintenance"><h2>Keeping this guide current</h2><p>API documentation comes from <code>Core/Sources/IMAP</code>. Walkthroughs and examples live in <code>Core/Sources/IMAP/IMAP.docc/Articles</code>, connected to the API through native DocC links. After changing either, run <code>python3 docs/generate_imap_companion.py</code> from the repository root. No server or Swift build is required.</p><p>These are illustrative examples, not captured sessions or executed tests. Current implementation limitations are preserved alongside protocol behavior.</p><details><summary>Contributor documentation workflow</summary>{workflow}</details></div></section>
{''.join(articles)}<p id="route-error" role="status" hidden>That topic could not be found. Choose a topic from the sidebar.</p><footer class="companion-footer">Thunderbird iOS · Generated from Swift documentation · <a href="#start">Back to start</a></footer></main></div></body></html>'''
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(document)
    print(f"Generated {OUTPUT}: {len(entries)} topics; {usage_count} source usage examples; CapabilityCommand usage lives in its DocC companion")


if __name__ == "__main__":
    render()
