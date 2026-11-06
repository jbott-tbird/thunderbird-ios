# Contributor documentation workflow

Generate a contributor view of IMAP without changing Swift access levels.

## Source and preview conventions

Access notices appear first in affected declaration-attached comments. Each type, protocol, and extension then starts its explanatory content with a Swift usage example. Purpose preserves the concise abstract; Overview and Protocol context explain behavior and relevant RFC rules. The labelled long Walkthrough is generated at the bottom of its Swift file. This file-end comment is detached, so it does not render on the symbol page in Documentation Preview; the linked DocC walkthrough article remains available. Functions and properties carry their own contracts.

Internal and private types carry a rendered Warning notice at the top of the entry. Members omit a warning when the enclosing type already explains the same access restriction; members with tighter restrictions and restricted setters retain their own warnings. DocC controls the native Warning color; Xcode does not expose a supported per-callout color override. Public getters with restricted setters have notices describing the setter. Members are classified individually: unannotated members of public structs are normally internal; protocol requirements and enum cases inherit their enclosing declaration's access. Unannotated members of a `private extension` are file-private. Extensions act as containers, not blanket access guarantees.

Within Swift usage examples, place the representative IMAP exchange before `let command = ...`, then show execution and result handling. Show concrete inputs and IMAP exchanges in fenced, language-labelled code blocks before explaining them. Format inline keywords, arguments, ranges, tags, flags, identifiers, and command-related numbers as code. Explain selected mailboxes, sequence numbers versus UIDs, quoted names, flags, wildcards, and response tags wherever they appear. `C:` and `S:` are explanatory direction labels, not wire bytes.

Long explanations are authored once in `IMAP.docc/Articles`, except `CapabilityCommand`: its header, usage, RFC context, and walkthrough are authored in `IMAP.docc/SymbolGuides/CapabilityCommand.md`, a DocC documentation extension that renders directly on the struct page. Its Swift declaration keeps a short summary, and the generator does not restore the moved header or footer. The response-handler header and member contracts stay in Swift. The generator synchronizes them into file-end Swift comments and the HTML companion. Edit articles rather than generated source regions or HTML. Short usage examples and contracts are authored in Swift. Access inventories come from SwiftSyntax declarations and exclude implicit synthesized members and dependency APIs; compiler symbol graphs remain authoritative.

## Xcode Build Documentation

In the Thunderbird workspace, use Product > Build Documentation (`Control-Shift-Command-D`) with the Debug configuration. `Core/Package.swift` now supplies `-symbol-graph-minimum-access-level private` and extension-block emission on every owned library/executable target: Account, Autoconfiguration, AutoconfigurationCLI, Core, EmailAddress, IMAP, JMAP, MIME, and SMTP. This includes public, internal, file-private, and private symbols when Xcode generates their documentation. Test targets and dependency packages keep their existing settings. Swift declaration access levels are unchanged.

Xcode reads these settings from the package target; an xcconfig passed only to a command-line build does not configure the keyboard shortcut. Allow Xcode to reload the changed manifest before rebuilding documentation. Release does not receive these Debug-only settings. The command-line driver sets `CORE_DOCUMENTATION_ACCESS_LEVEL` for its explicit internal/private profiles; the default in Xcode is private.

These graph flags use PackageDescription's `unsafeFlags` API because there is no typed symbol-graph access setting. This is the local contributor configuration; SwiftPM applies its unsafe-flag dependency restrictions when products are distributed as versioned package dependencies. See [SwiftSetting.unsafeFlags](https://developer.apple.com/documentation/packagedescription/swiftsetting/unsafeflags%28_%3A_%3A%29).

## Source-only checks

From the repository root:

```sh
python3 docs/generate_imap_companion.py
python3 docs/build_imap_docs.py
git diff --check
```

The first command updates comments, access navigation, and companion HTML. The second verifies installed compiler, extractor, SwiftPM, and DocC options against the checked-in configuration, then evaluates the package manifest to check contributor flags on every library/executable target. Neither builds IMAP. The inventory helper runs as a small Swift tool using the selected Xcode's SwiftParser and SwiftSyntax; it parses sources without resolving package imports.

## Internal extraction

```sh
python3 docs/build_imap_docs.py --driver xcode --access internal --build --output "$HOME/Desktop/IMAP-internal.doccarchive"
```

This invokes `xcodebuild docbuild -scheme IMAP -destination generic/platform=macOS` from `Core`, applying a run-specific copy of `docs/imap-docs.xcconfig` with `IMAP_DOCUMENTATION_ACCESS_LEVEL=internal` written into it. `-xcconfig` applies overrides, so profile selection must be written into that copy rather than relying on a conflicting command-line variable. Its compiler setting is `-symbol-graph-minimum-access-level internal`, and `DOCC_MINIMUM_ACCESS_LEVEL=internal` sets Xcode’s separate documentation extraction threshold. Both stages must agree. The xcconfig resolves the extractor threshold by `PRODUCT_MODULE_NAME`: Core-owned modules receive the selected contributor level, while third-party modules use public extraction. Compiler flags come from the owned package targets rather than being forced onto dependencies. The resulting graph includes internal, package, public, and open declarations, where present, and excludes private and file-private declarations. The driver checks for internal ``CopyCommand`` and ``CapabilityCommand`` in the graph, then verifies that the CapabilityCommand symbol page, walkthrough link, and navigator/filter entry exist in the archive.

The stand-alone extractor spells the setting `-minimum-access-level internal`. This is a symbol extraction setting, not an `OTHER_DOCC_FLAGS` option. Xcode emits graphs through the compiler, which uses the longer spelling. The xcconfig is command-local; the package also supplies the Debug contributor defaults used by the Xcode shortcut. Neither changes Swift declaration access levels.

## Full contributor extraction

```sh
python3 docs/build_imap_docs.py --driver xcode --access private --build --output "$HOME/Desktop/IMAP-contributors.doccarchive"
```

The private profile supplies `-symbol-graph-minimum-access-level private` and `DOCC_MINIMUM_ACCESS_LEVEL=private`, including private, file-private, internal, package, public, and open declarations, where present. Use it for the private executor, transport helpers, and stored state. The driver checks internal ``CopyCommand`` and ``CapabilityCommand`` plus private `IMAPClient.execute(command:)`. Internal extraction alone cannot include private symbols.

Both profiles emit extension-block symbols for additions to dependency types. Private-only names in shared inventory prose use inline code so internal archives do not link to omitted symbols. Their attached comments belong to the private symbol pages when those symbols are extracted.

These commands build documentation and required Swift dependencies. Open the resulting archive in Xcode to browse it. Documentation Preview reads attached source comments. The ordinary Product > Build Documentation action now gets all access levels from the package Debug settings; the driver additionally provides explicit extraction profiles, strict diagnostics, and post-build archive checks.

## Swift Package Manager alternative

```sh
python3 docs/build_imap_docs.py --driver swiftpm --access private --build --output "$HOME/Desktop/IMAP-swiftpm.doccarchive"
```

Use `--access internal` for the smaller view. This needs no DocC plugin and uses the same package contributor configuration. The driver invokes the built-in command:

```sh
swift package --package-path Core --scratch-path RUN_DIRECTORY/swiftpm dump-symbol-graph --minimum-access-level private --emit-extension-block-symbols
```

SwiftPM forwards `--minimum-access-level private` to the extractor's `-minimum-access-level private`. It may build other package targets while dumping graphs. The driver passes only IMAP graphs, including its extension graphs, to `xcrun docc convert Core/Sources/IMAP/IMAP.docc` and checks the same access sentinels.

## Validation

The IMAP navigator starts with expandable Public API, Internal Implementation, and Private Implementation Details article nodes. These links sit directly under Topics without repeating each name as a section heading. Each access group contains its applicable Client, Commands, Enums, Extensions, Handlers, Helpers, and Models categories. Response handlers are grouped under Handlers even when their source is in Commands. Category pages are generated only when they contain navigable types or a substantive extension guide; member-only details stay in the access inventory instead of creating empty navigation branches. Category navigation lists top-level types. Walkthrough articles are curated under their owning type through DocC documentation extensions; extension-only files use category Guides. Article identifiers are distinct from symbol names to avoid links reopening the symbol instead of the full walkthrough. properties, methods, initializers, and nested types remain under their owning type rather than appearing alongside it. Access inventories classify individual members and restricted setters. Private-only names remain code-formatted in shared inventories. Standalone private functions are curated under Private Implementation Details and their source category, rather than appearing under the module root. The internal-profile driver uses a temporary catalog copy with private-only function curation removed, so strict conversion does not link to excluded symbols. Restricted setters appear on the readable property and in the private inventory; they are not separate callable APIs.

Before a build, inspect source/configuration diffs, preserve executable Swift, regenerate twice to check idempotence, and validate companion anchors and code formatting. Source inspection cannot prove compiled symbol-link resolution. After an authorized documentation build, inspect DocC diagnostics and actual symbol access levels, then open the archive to review navigation, usage, Warning notices, walkthroughs, and setter descriptions. Both build paths run a separate IMAP-only DocC conversion with warnings treated as errors. Xcode may also generate dependency documentation; dependency warnings are not promoted to errors by this workflow. The driver also rejects missing access sentinels and unresolved topic references.

Every build keeps derived data, graphs, and logs together in a unique temporary directory. Failures print diagnostics before cleanup; run-owned temporary files are removed on completion or exceptions. Only the requested archive remains, and existing archives are never overwritten. Swift snippets and IMAP transcripts remain illustrative; documentation generation does not execute them against a server.

## References

[Swift access control](https://docs.swift.org/latest/documentation/the-swift-programming-language/accesscontrol/) defines member defaults, extension visibility, and restricted setters. The [Swift-DocC maintainer's Xcode extraction example](https://forums.swift.org/t/trying-to-compile-private-symbol-graph-for-docc-on-the-web/65473/4) explains the compiler flags. The driver checks installed tool help because compiler, SwiftPM, and extractor option names differ.
