# Namespace walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with Namespace.

## Code connection

This walkthrough documents ``Namespace`` in `Core/Sources/IMAP/Models/Namespace.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
S: * NAMESPACE (("" "/")) NIL (("Shared/" "/"))
```


### Reading the syntax

`NAMESPACE` is an argument-free discovery command, though only its response is shown.
It describes roots for mailbox names, the containers apps usually display as folders;
it does not list actual messages or select a working mailbox.

The three reply groups are personal, other-user, and shared, in that order. The
personal ((`""` `"/"`)) means one root with empty name prefix and / separator. `NIL` in
the second slot means no other-user group. ((`"Shared/"` `"/"`)) gives a shared prefix
and separator, allowing a name such as Shared/Team. Quotes delimit strings, and nested
parentheses group roots and their fields. (`"Flat"` `NIL`) has prefix Flat and no
separator, so `NIL` there describes a flat namespace rather than an absent entire group.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative inputs and current mappings; identifiers and server text may vary.

Domain values: Scope.user + prefix `""` + delimiter /, and Scope.shared + prefix Shared/
+ delimiter /. The missing other-user group contributes no value to the array.

A shared child name Team under Shared/ addresses Shared/Team using that server prefix.
A namespace description (`"Flat"` `NIL`) yields delimiter nil, not the default dot.
Namespace(.user) constructed locally instead uses prefix `""` and delimiter . by default.
The model describes roots; use `LIST` to discover mailboxes within them.

## References

- [RFC 2342](https://www.rfc-editor.org/rfc/rfc2342.html)
