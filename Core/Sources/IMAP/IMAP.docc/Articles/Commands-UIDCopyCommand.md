# UIDCopyCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with UIDCopyCommand.

## Code connection

This article accompanies ``IMAPClient`` and explains the implementation in `Core/Sources/IMAP/Commands/UIDCopyCommand.swift`.

For API contracts, see ``IMAPClient``. Return to <doc:IMAP> to browse the other IMAP walkthroughs.

## Swift usage

```swift
// Inside an async throwing IMAPClient instance method,
// after connecting and authenticating:
try await select(mailbox: MailboxName("INBOX"))

let identifiers = MessageIdentifierRange<UID>(101...102)
let messages = UIDSet(range: identifiers)
let command = UIDCopyCommand(messages, to: MailboxName("Archive"))

try await execute(command: command)
```

This is an implementation example inside `IMAPClient`, where the private `execute(command:)` method is accessible. `UIDCopyCommand` is internal to the IMAP module; there is currently no public `IMAPClient.copy` method. The session must already be connected and authenticated, and `Archive` must exist.

Unlike the sequence-number form, `101...102` denotes existing UIDs in that inclusive range, not message positions `101` and `102`. Those identifiers must belong to the selected mailbox and its current `UIDVALIDITY`. Execution copies matching messages while retaining the originals, returns `Void` on success, and does not expose a `COPYUID` mapping. Constructing the command does not itself send it. The executor chooses the actual tag; the wire transcript's `A001` is illustrative.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 UID COPY 101:102 "Archive"
S: A001 OK [COPYUID 777 101:102 501:502] UID COPY completed
```

#### Example 2

```imap
C: A001 UID COPY 101:102 "Archive"
S: A001 NO Permission denied
```


### Reading the syntax

A mailbox is the server container that mail apps usually display as a folder.
Assume a source mailbox was selected earlier; its name is not repeated in `UID COPY`.
`UID` tells `COPY` to interpret `101:102` as existing UIDs from `101` through `102` inclusive,
not the 101st and 102nd positions. A `UID` belongs to one mailbox/`UIDVALIDITY` identity;
it is not the Message-ID from a message header. Gaps in `UID` ranges are possible.
`"Archive"` is one quoted destination mailbox name. `COPY` preserves source messages.

`COPYUID` has three arguments: `777` is the destination's `UIDVALIDITY` marker;
`101:102` lists the source UIDs; `501:502` lists corresponding newly assigned destination
UIDs. Here `101` maps to `501` and `102` to `502`. The wrapper does not expose this mapping.
Permission denied means the server refused the requested copy.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Copy existing UIDs `101` through `102` from the selected mailbox into Archive,
keeping the originals.

Result: Void. The `COPYUID` code identifies destination `UIDVALIDITY` `777` and the
source-to-destination `UID` mapping; the current handler does not expose that mapping.
Source messages remain present, and destination UIDs `501:502` belong to Archive.

Result: handler failure rather than a partial-copy report.

## References

- [RFC 3501, section 6.4.7](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.7)
- [RFC 3501, section 6.4.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.8)
- [RFC 4315](https://www.rfc-editor.org/rfc/rfc4315.html)
