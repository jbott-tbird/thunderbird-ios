# SelectCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with SelectCommand.

## Code connection

This walkthrough documents ``SelectCommand``, ``SelectHandler`` in `Core/Sources/IMAP/Commands/SelectCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 SELECT "INBOX"
S: * FLAGS (\Seen \Answered \Flagged \Deleted \Draft)
S: * 8 EXISTS
S: * 1 RECENT
S: * OK [UNSEEN 3] First unseen message
S: * OK [UIDVALIDITY 777] UIDs valid
S: * OK [UIDNEXT 103] Next UID
S: A001 OK [READ-WRITE] SELECT completed
```


### Reading the syntax

`SELECT "INBOX"` makes INBOX the working mailbox for later `FETCH`, `COPY`, `STORE`, and
other selected-mailbox commands. Mailboxes are message containers usually shown as
folders; selecting one does not select a particular message. INBOX is the special
incoming-mail mailbox name. Quotes delimit the name as one argument.

`FLAGS` (...) lists available message-state flags: `\Seen` means read, `\Answered` replied,
`\Flagged` starred/flagged, `\Deleted` marked for removal, and `\Draft` unfinished.
`8` EXISTS means eight messages currently exist; `1` `RECENT` is the protocol's recent-arrival
count, not the unread count. `[UNSEEN 3]` identifies the first unread message's position.
`[UIDVALIDITY 777]` is the mailbox UID-generation marker, not a message `UID`; `[UIDNEXT 103]`
is the predicted next assigned `UID`, not a guarantee that `UID` `103` already exists.
`[READ-WRITE]` says this selection permits changes. Brackets enclose response codes;
the explanatory words after them are server prose, not additional fields.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Open INBOX as the working mailbox, requesting read/write access for later
message operations.

Result: messageCount `8`, recentCount `1`, uidValidity `777`, nextUID `103`.
Current implementation also stores `3` in unseenCount, although this `UNSEEN` code
means first unseen sequence number `3`, not three unread messages. `FLAGS` and the
access-mode code are not retained. Use `STATUS` `UNSEEN` for an actual unread count.

## References

- [RFC 3501, section 6.3.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.1)
