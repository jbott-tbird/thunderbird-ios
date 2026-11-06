# CapabilityCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with CapabilityCommand.

## Code connection

This walkthrough documents ``CapabilityCommand``, ``CapabilityHandler`` in `Core/Sources/IMAP/Commands/CapabilityCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 CAPABILITY
S: * CAPABILITY IMAP4rev1 IDLE AUTH=PLAIN
S: A001 OK CAPABILITY completed
```

#### Example 2

```imap
C: A001 CAPABILITY
S: A001 NO Capability lookup unavailable
```


### Reading the syntax

`CAPABILITY` has no arguments. It asks which protocol features the server supports;
it neither lists folders nor fetches messages. Mailboxes (the folder-like message
containers) are discovered separately with `LIST`. No selected mailbox is required.

In * `CAPABILITY` `IMAP4rev1` `IDLE` `AUTH=PLAIN`, each word is one feature token. `IMAP4rev1`
names the base revision; `IDLE` advertises pushed notifications; `AUTH=PLAIN` advertises
a login mechanism. = connects a capability name to its parameter, not credentials.
`OK` confirms discovery completed; `NO` with explanatory text reports a refused request.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Ask for supported feature tokens; this command has no arguments and selects
no folder.

Result: three Capability values with rawValue `IMAP4rev1`, `IDLE`, and `AUTH=PLAIN`.
The leading * `CAPABILITY` labels the data response; `A001` identifies completion.

Result at the handler: IMAPError.commandFailed with the server text; no array.
The client's execute method wraps handler failures as a command-level failure.

## References

- [RFC 3501, section 6.1.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.1.1)
