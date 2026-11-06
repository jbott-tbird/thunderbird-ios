# UIDStoreCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with UIDStoreCommand.

## Code connection

This walkthrough documents ``UIDStoreCommand`` in `Core/Sources/IMAP/Commands/UIDStoreCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 UID STORE 101 +FLAGS.SILENT (\Flagged)
S: A001 OK UID STORE completed
```

#### Example 2

```imap
C: A002 UID STORE 101 +FLAGS (\Flagged)
S: * 2 FETCH (UID 101 FLAGS (\Flagged))
S: A002 OK UID STORE completed
```


### Reading the syntax

Assume a mailbox (server folder-like container) was selected earlier. `UID STORE`
changes metadata of `UID` `101`, not the 101st message in the current order. UIDs are
stable within the same mailbox/`UIDVALIDITY`; sequence positions can shift.

`+FLAGS` adds flags; `-FLAGS` removes flags; plain `FLAGS` replaces them. .SILENT requests
no ordinary `FETCH` confirmation for this flag change. (`\Flagged`) is a list containing
the system flag used for starring/flagging a message. A backslash marks a system flag;
parentheses delimit the list. The variant without .SILENT returns a `FETCH` update.
In that update, `2` is current sequence position, `UID` `101` identifies the message, and
`FLAGS` (`\Flagged`) is the resulting state. `OK` completes the metadata change.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Add the starred/flagged marker to `UID` `101`, suppressing the usual `FETCH`
confirmation.

Result: Void; the message with `UID` `101` gains the Flagged flag.

Plain English: Add the starred/flagged marker to `UID` `101` and allow a `FETCH` confirmation.
The `FETCH` prefix is sequence number `2`. This non-silent update is valid protocol
but is not collected by the current void handler and can cause a client failure.

## References

- [Gmail IMAP extension guide](https://developers.google.com/workspace/gmail/imap/imap-extensions)
- [RFC 3501, section 6.4.6](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.6)
- [RFC 3501, section 6.4.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.8)
