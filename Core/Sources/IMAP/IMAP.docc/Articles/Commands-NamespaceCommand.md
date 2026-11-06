# NamespaceCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with NamespaceCommand.

## Code connection

This walkthrough documents ``NamespaceCommand``, ``NamespaceHandler`` in `Core/Sources/IMAP/Commands/NamespaceCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 NAMESPACE
S: * NAMESPACE (("" "/")) NIL (("Shared/" "/"))
S: A001 OK NAMESPACE completed
```


### Reading the syntax

`NAMESPACE` has no arguments. It asks for the roots under which mailbox names are
organized, not the actual folders or messages. A mailbox is the server container
usually shown as a folder. The reply has three groups in fixed order: personal,
other users, and shared. Parentheses group descriptions within each category.

((`""` `"/"`)) describes one personal root: empty prefix `""` and separator /.
The middle `NIL` means no other-user namespace was returned, not a literal folder
named `NIL`. ((`"Shared/"` `"/"`)) describes a shared root whose names begin Shared/;
Shared/Team would name Team under that prefix. Quotes delimit strings. A delimiter
`NIL` inside a description means no hierarchy separator, unlike an absent whole group.
The final tagged `OK` confirms discovery completed; it does not select a mailbox.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Discover personal, other-user, and shared name roots; there are no command
arguments.

Result: a .user namespace with empty prefix and / delimiter, followed by a .shared
namespace with prefix Shared/ and / delimiter. The middle `NIL` means no other-user
namespace; it does not create an empty Namespace entry. A `NIL` delimiter inside a
description means a flat namespace and becomes delimiter nil.

## References

- [RFC 2342, section 5](https://www.rfc-editor.org/rfc/rfc2342.html#section-5)
