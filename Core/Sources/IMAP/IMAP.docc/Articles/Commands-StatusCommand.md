# StatusCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with StatusCommand.

## Code connection

This walkthrough documents ``StatusCommand``, ``StatusHandler`` in `Core/Sources/IMAP/Commands/StatusCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 STATUS "INBOX" (MESSAGES RECENT UNSEEN)
S: * STATUS "INBOX" (MESSAGES 8 RECENT 1 UNSEEN 2)
S: A001 OK STATUS completed
```


### Reading the syntax

`STATUS` names a mailbox explicitly and asks for metadata without changing the selected
working mailbox. `"INBOX"` is the incoming-mail container, usually displayed as a folder;
quotes delimit one name. (`MESSAGES` `RECENT` `UNSEEN`) is the requested field list.

`MESSAGES` `8` means eight messages total; `RECENT` `1` means one protocol-recent arrival;
`UNSEEN` `2` means two unread messages. Here `UNSEEN` is a count, unlike `SELECT`'s [`UNSEEN` n]
code, which names a position. The * `STATUS` response repeats the mailbox name so the
counts can be associated with it. `HIGHESTMODSEQ` `900` is an extension version marker
for metadata changes, not message position `900` or `UID` `900`.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Read INBOX's total, protocol-recent, and unread counts without changing the
working mailbox.

Result: messageCount `8`, recentCount `1`, unseenCount `2`; other unrequested fields are nil.
The mailbox stays unselected, or the previous selection stays in effect.

With `CONDSTORE` support, an extended response can include `HIGHESTMODSEQ` `900`.
The parser stores this as modification metadata; it is not a message `UID` or date.

## References

- [RFC 3501, section 6.3.10](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.10)
- [RFC 7162](https://www.rfc-editor.org/rfc/rfc7162.html)
- [RFC 7889](https://www.rfc-editor.org/rfc/rfc7889.html)
- [RFC 8438](https://www.rfc-editor.org/rfc/rfc8438.html)
- [RFC 8474](https://www.rfc-editor.org/rfc/rfc8474.html)
