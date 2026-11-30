# How to Document

This guide provides detailed instructions for contributing to and maintaining the documentation for the Thunderbird for iOS project. It explains the tools used, the structure of the documentation, and guidelines for creating and editing content.

We use [mdbook](https://rust-lang.github.io/mdBook/) to generate the documentation. The source files for the documentation are located in the `docs/` directory.

## Contributing

If you'd like to contribute to this project, please familiarize yourself with our [Contribution Guide](CONTRIBUTING.md).

To add or modify the documentation, please edit the markdown files located in the `docs/` directory using standard Markdown syntax, including [GitHub flavored Markdown](https://github.github.com/gfm/). You can use `headers`, `lists`, `links`, `code blocks`, and other Markdown features to structure your content.

For creating diagrams, we use the [mermaid](https://mermaid-js.github.io/mermaid/#/) syntax. To include mermaid diagrams in your Markdown files, use the following syntax:

````markdown
```mermaid
graph TD;
    A-->B;
    A-->C;
    B-->D;
    C-->D;
```
````

Result:

```mermaid
graph TD;
    A-->B;
    A-->C;
    B-->D;
    C-->D;
```

### Adding a New Page

To add a new page, create a markdown file in the `docs/` directory or within a suitable subfolder. For example:

- To create a new top-level page: `docs/new-page.md`.
- To create a page within a subfolder: `docs/subfolder/new-subpage.md`.

To include the new page in the table of contents, add a link to the `SUMMARY.md` file pointing to newly created page.

### Organizing with Subfolders

Subfolders in the `docs/` folder can be used to organize related documentation. This can be useful if related topics should be grouped together. For example, we have a subfolder named `architecture/` for all documentation related to our application's architecture.

### Linking New Pages in the Summary

The `SUMMARY.md` file serves as the table of contents (TOC) for the documentation. To include the new page in the TOC, a link needs to be added in the `SUMMARY.md` file, like so:

```markdown
- [Page Title](relative/path/to/file.md)
```

Indentation is used to create hierarchy in the TOC:

```markdown
- [Page Title](relative/path/to/file.md)
  - [Subpage Title](relative/path/to/subfolder/file.md)
```

## Documentation Toolchain

The documentation is built using mdbook and several extensions. Follow these steps to set up the required tools.

### Install mdbook and extensions

Ensure you have [Cargo](https://doc.rust-lang.org/cargo/) installed, then run:

```shell
./docs/install.sh
```

This script installs `mdbook` and the required extensions and other dependencies.

Use --force to update the dependencies, recommended when mdbook was updated:

```shell
./docs/install.sh --force
```

### Extensions

We use the following mdbook extensions:

- [mdbook-external-links](https://github.com/jonahgoldwastaken/mdbook-external-links) for opening external links in a new tab.
- [mdbook-last-changed](https://github.com/badboy/mdbook-last-changed) for last change date inclusion.
- [mdbook-mermaid](https://github.com/badboy/mdbook-mermaid) for diagram generation.
- [mdbook-pagetoc](https://github.com/slowsage/mdbook-pagetoc) for automatic page table of contents.

## Building the Documentation

Once you have `mdbook` and its extensions installed, you can build the documentation by running this command:

```shell
mdbook build docs
```

The generated documentation will be available in the `book/docs/latest/` folder.

To preview the documentation, run the following command:

```shell
mdbook serve docs --open
```

The `mdbook serve docs` command will serve the book at [http://localhost:3000](http://localhost:3000) and rebuild the documentation on changes. The `--open` option will open the book in your web browser and is optional.

## IMAP companion and DocC articles

The [IMAP companion](imap/index.html) is a static HTML guide generated from the DocC comments in `Core/Sources/IMAP` and the Markdown articles in `Core/Sources/IMAP/IMAP.docc/Articles`. The catalog's `IMAP.md` module landing page organizes the articles by source folder. Swift type/extension comments start with Swift usage, preserve the abstract under a Purpose heading, and include a labelled Walkthrough section in the same attached DocC block where a detailed walkthrough exists. This lets Documentation Preview display the examples on the current symbol page. The DocC articles remain the editable source for the walkthroughs.

Each struct, class, enum, protocol, and extension must start its own attached DocC comment with `## Swift usage` and a fenced Swift example, including nested types and secondary declarations in a file. Put the preserved abstract under `## Purpose` after the usage section. Label longer protocol explanations with `## Walkthrough`, nesting their subheadings beneath it. A file-wide example does not replace a declaration-specific one. Keep short usage examples in their owning Swift comments; keep long protocol walkthroughs in articles. COPY and UID COPY currently obtain their usage sections from their synchronized walkthroughs. The generator validates coverage for every type/extension declaration before rendering the companion.

Usage examples must use existing APIs, explain whether they require a public call site, the IMAP module, a particular file, an existing channel/context, or an async throwing method, and distinguish constructing/tagging a command from sending it. Internal handler examples illustrate pipeline setup; they are not a replacement for the managed client lifecycle. Render checks do not prove snippets compile or execute successfully.

Command usage listings should show the task, required session state, concrete arguments, execution, and the resulting value or side effect. Include representative `// C:` and `// S:` IMAP lines inside the Swift listing so readers can connect the code to the protocol without leaving the example. Identify illustrative tags and replies; `execute(command:)` assigns its own tag. State whether identifiers are sequence positions or UIDs, and select a source mailbox before message operations. Explain relevant collector limitations alongside the result. Avoid examples that stop at construction or `tagged(_:)`. Internal execution examples belong inside an async throwing `IMAPClient` instance method in `IMAPClient.swift`, where the private executor is accessible. Give the public client equivalent when one exists; do not invent public methods for internal-only commands.

Articles link back to relevant public API symbols using double-backtick symbol links. These links connect the conceptual content to API reference pages in DocC. Internal command/handler names stay inline code rather than links to symbols that may be absent from a public symbol graph. The internal implementation source path is included in each article. The catalog sits within the IMAP package target; no runtime resource or package dependency was added.

Open `docs/imap/index.html` directly in a browser; the companion does not need a server or a Swift build. Its search, filters, stable topic/section links, and transcript copying remain available. Native article and public-symbol links are also rendered as companion topic links, and each topic links to its DocC article source.

After changing Swift API comments or an article, synchronize the declaration-attached walkthrough comments and regenerate the tracked HTML from the repository root:

```shell
python3 docs/generate_imap_companion.py
```

Edit API comments in Swift and walkthrough content in the DocC articles rather than the generated HTML. The generator updates one marked walkthrough region within each file’s primary DocC block, using hidden `@Comment` directives as boundaries. It preserves the purpose abstract under Purpose and the API contracts, enforces usage-first ordering, and removes blank source lines that would detach the comment from its declaration. Do not hand-edit that generated region; change its article and rerun the generator. No detached example footer is generated. A source-editor Documentation Preview needs the walkthrough in the selected symbol’s attached comment; a separate article link or file-end comment is not a substitute for inline content. A walkthrough must show a fenced command/response or concrete input before the explanation that refers to it. Use Markdown backticks for inline IMAP keywords, arguments, numbers, ranges, identifiers, and compound syntax such as `COPYUID 777 101:102 501:502`. Leave raw wire text unchanged inside fenced transcripts. Label alternative replies as independent outcomes and include the matching command when available.

To add an article, use its file-based identifier (for example, `Commands-CopyCommand.md`), add a `<doc:Commands-CopyCommand>` See Also link to the primary Swift comment as the initial synchronization location, and curate it in the module landing page's Topics section. The generator replaces that initial link with the walkthrough in the primary DocC block; later runs keep the marked region there. The generator requires exactly one walkthrough per IMAP Swift file. The catalog is the single source of walkthrough content for both DocC and the companion; the previous JSON store has been removed.

The companion HTML remains local repository documentation, not a hosted DocC archive. Isolated documentation-only conversions verified that COPY and UID COPY render a Swift usage listing before their IMAP exchanges, with generation markers hidden. The Swift examples explicitly run inside an IMAPClient instance method because the command types are internal and its executor is private; they do not invent a public copy API. The examples were checked against the implementation and dependency initializer signatures, not compiled or executed against a server. Live Xcode behavior and full-package symbol resolution have not been automated. No Xcode build or package build is required just to regenerate the companion.
