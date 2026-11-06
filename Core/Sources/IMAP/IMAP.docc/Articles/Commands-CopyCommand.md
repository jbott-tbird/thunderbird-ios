# CopyCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with CopyCommand.

## Code connection

This walkthrough documents ``CopyCommand`` in `Core/Sources/IMAP/Commands/CopyCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Swift usage

```swift
// Inside an async throwing IMAPClient instance method in IMAPClient.swift,
// after connecting and authenticating.
// Copy positions 2 through 3 from INBOX into Archive.
try await select(mailbox: MailboxName("INBOX"))
// Archive must already exist.
let positions = MessageIdentifierRange<SequenceNumber>(2...3)
let messages = SequenceSet(range: positions)

// Representative IMAP exchange; execute chooses the actual tag.
// C: A001 COPY 2:3 "Archive"
// S: A001 OK COPY completed

let command = CopyCommand(messages, to: MailboxName("Archive"))

// Send the command and wait for completion; failures throw.
try await execute(command: command)
// COPY keeps the originals in INBOX; the wrapper returns Void.
// A server COPYUID response is not exposed as a destination-UID mapping.
```

Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the comments label direction; they are not wire bytes. Replies and tags are illustrative. There is currently no public `IMAPClient.copy` method.

## Walkthrough

### Copy messages into another mailbox

```imap
C: A001 COPY 2:3 "Archive"
S: A001 OK COPY completed
```

#### Reading the syntax

`C:` and `S:` label client/server direction and are not transmitted. `A001` is an arbitrary request tag, echoed by the reply; it is not a message number. `COPY` is the command name.

A mailbox is a server-side message container, usually shown as a folder in a mail app. Assume `SELECT "INBOX"` opened the source mailbox earlier. `COPY` uses that selected mailbox implicitly; `"Archive"` names the destination. Quotes delimit one string and permit spaces, such as `"Old Projects"`; they are not part of the mailbox name.

`2:3` is an inclusive sequence-number range: copy messages currently at positions `2` and `3`. Likewise, `2:5` includes positions `2`, `3`, `4`, and `5`; `2,5` selects only positions `2` and `5`. These positions are not UIDs. Sequence numbers can shift after an expunge; UIDs remain stable within the same mailbox and `UIDVALIDITY`.

#### What the reply means

`A001 OK COPY completed` confirms completion of the request tagged `A001`. The server copied both messages into Archive and left the originals in the selected source mailbox. The wrapper returns Swift `Void`, meaning no result payload. It does not return the destination mailbox or its messages.

### When the server supplies destination UIDs

This is an alternative completion of the same kind of request, not another reply after the earlier command completed.

```imap
C: A001 COPY 2:3 "Archive"
S: A001 OK [COPYUID 777 101:102 501:502] COPY completed
```

`[COPYUID 777 101:102 501:502]` is a structured response code. `COPYUID` labels the mapping; `777` is the destination mailbox's `UIDVALIDITY` marker, not a message UID. `101:102` lists source UIDs and `501:502` lists corresponding destination UIDs. Source UID `101` maps to destination UID `501`, and `102` maps to `502`. These fields are UIDs even though the request selected messages by their positions.

The `UIDPLUS` extension defines this mapping. The current wrapper still returns `Void` and does not expose the mapping to its caller.

### When the destination is missing

This is a separate failure example.

```imap
C: A001 COPY 2:3 "Archive"
S: A001 NO [TRYCREATE] Destination does not exist
```

`NO` means the operation was refused. `[TRYCREATE]` suggests creating the missing destination mailbox and trying again; neither the server nor this wrapper automatically creates it. `Destination does not exist` is explanatory server text. A leading `*`, if present on another response, would mark untagged data rather than this tagged command completion.

## References

- [RFC 3501, section 6.4.7](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.7)
- [RFC 4315](https://www.rfc-editor.org/rfc/rfc4315.html)
