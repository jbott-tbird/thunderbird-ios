# ExamineCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with ExamineCommand.

## Code connection

This walkthrough documents ``ExamineCommand``, ``ExamineHandler`` in `Core/Sources/IMAP/Commands/ExamineCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 EXAMINE "INBOX"
S: * FLAGS (\Seen \Answered \Flagged \Deleted \Draft)
S: * 8 EXISTS
S: * 0 RECENT
S: * OK [UIDVALIDITY 777] UIDs valid
S: * OK [UIDNEXT 103] Next UID
S: A001 OK [READ-ONLY] EXAMINE completed
```


### Reading the syntax

`EXAMINE "INBOX"` makes INBOX the working mailbox in read-only mode. Mailbox means
a server message container usually shown as a folder. INBOX is the incoming mailbox;
quotes delimit its name. Later `FETCH` requests can read this selection's messages.

`FLAGS` (...) lists state markers: `\Seen` read, `\Answered` replied, `\Flagged` starred,
`\Deleted` marked for removal, and `\Draft` unfinished. EXISTS is the total message
count; `RECENT` counts protocol-recent arrivals, not unread messages. `UIDVALIDITY` is
the mailbox's UID-generation marker, and `UIDNEXT` predicts the next assigned identifier.
`[READ-ONLY]` confirms the access mode rather than describing a message flag. The
bracketed codes are structured data; the words following them are explanatory text.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Open INBOX as the working mailbox in read-only mode for later message
inspection.

Result: MailboxStatus with messageCount `8`, recentCount `0`, uidValidity `777`, nextUID `103`.
The shared collector ignores the `FLAGS` list and `READ-ONLY` code. They are protocol
context rather than additional fields returned by this implementation.

## References

- [RFC 3501, section 6.3.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.2)
