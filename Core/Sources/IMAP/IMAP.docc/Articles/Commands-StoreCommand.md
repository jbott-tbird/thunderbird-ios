# StoreCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with StoreCommand.

## Code connection

This walkthrough documents ``StoreCommand`` in `Core/Sources/IMAP/Commands/StoreCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 STORE 2 +FLAGS.SILENT (\Seen)
S: A001 OK STORE completed
```

#### Example 2

```imap
C: A002 STORE 2 +FLAGS (\Seen)
S: * 2 FETCH (FLAGS (\Seen))
S: A002 OK STORE completed
```


### Reading the syntax

Assume a mailbox (server folder-like container) was selected earlier. `STORE` changes
message metadata there, not body text. The argument `2` selects its current second
message by sequence number. Positions can shift; `UID STORE` is the identifier form.

`+FLAGS` adds the listed flags, `-FLAGS` removes them, and `FLAGS` without a sign replaces
the whole flag set. (`\Seen`) is a one-item flag list: Seen means read. Other common
system flags include `\Answered` (replied), `\Flagged` (starred/flagged), and `\Deleted`
(marked for later expunge). Parentheses group flags; the backslash marks system names.
.SILENT suppresses the usual `FETCH` flag confirmation for this change, not every
possible server notification. Without it, * `2` `FETCH` reports the resulting flags;
`OK` confirms command completion. The implementation caveat below still applies.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Add the read flag to position `2`; suppress the usual `FETCH` confirmation of
this flag change.

Result: Void; the server adds Seen without the normal `FETCH` confirmation.

Plain English: Add the read flag to position `2` and allow a `FETCH` reply describing its
resulting flags.
The non-silent form can return updated flags. The shared void handler currently
rejects that `FETCH` response instead of returning or collecting the flag set.

## References

- [Gmail IMAP extension guide](https://developers.google.com/workspace/gmail/imap/imap-extensions)
- [RFC 3501, section 6.4.6](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.6)
