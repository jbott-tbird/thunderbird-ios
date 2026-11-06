# NoopCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with NoopCommand.

## Code connection

This walkthrough documents ``NoopCommand``, ``NoopHandler`` in `Core/Sources/IMAP/Commands/NoopCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 NOOP
S: * 9 EXISTS
S: * 2 EXPUNGE
S: * 3 FETCH (FLAGS (\Seen))
S: A001 OK NOOP completed
```

#### Example 2

```imap
C: A002 NOOP
S: A002 OK NOOP completed
```


### Reading the syntax

`NOOP` has no arguments and makes no explicit mailbox change; it gives the server an
opportunity to report changes. Assume a working mailbox (folder-like message container)
was selected earlier so the message positions in these updates have context.

`9` EXISTS means nine messages exist at that point in the response stream. `2` `EXPUNGE`
means the message at position `2` was removed, shifting later positions down. The
following `3` `FETCH` refers to position `3` as it exists after that removal, and `FLAGS`
(`\Seen`) means that message is read. Parentheses group state flags; `\Seen` is a system
flag, not a mailbox name. These prefixes are positions, not stable UIDs.
The next `NOOP` with only `OK` means polling succeeded without a reported change.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Poll for pending changes without an explicit mailbox mutation; there are no
arguments.

Result: expunge(`2`), fetch(`3`, [flags containing Seen]), then status(messageCount: `9`).
This collector appends its accumulated count status only at tagged completion,
so the returned event order is not a verbatim replay of the wire order.

Plain English: Poll for pending changes without an explicit mailbox mutation; there are no
arguments.
Result: an empty event array; successful polling does not guarantee a change.

## References

- [RFC 3501, section 6.1.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.1.2)
