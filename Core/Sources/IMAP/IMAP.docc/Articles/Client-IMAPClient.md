# IMAPClient walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with IMAPClient.

## Code connection

This walkthrough documents ``IMAPClient`` in `Core/Sources/IMAP/IMAPClient.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 CAPABILITY
S: * CAPABILITY IMAP4rev1 IDLE OBJECTID
S: A001 OK CAPABILITY completed
```

#### Example 2

```imap
C: A002 STATUS "INBOX" (MESSAGES RECENT UNSEEN)
S: * STATUS "INBOX" (MESSAGES 8 RECENT 0 UNSEEN 2)
S: A002 OK STATUS completed
```

#### Example 3

```imap
C: A003 UID FETCH 101 (UID FLAGS)
S: * 2 FETCH (UID 101 FLAGS (\Seen))
S: A003 OK UID FETCH completed
```

#### Example 4

```imap
C: A004 IDLE
S: + idling
S: * 9 EXISTS
```

#### Example 5

```imap
C: DONE
S: A004 OK IDLE completed
```


### Reading the syntax

A mailbox is IMAP's server-side message container, normally shown as a folder.
`SELECT "INBOX"` (not repeated in these excerpts) would make INBOX the working mailbox;
`FETCH` and `IDLE` changes then refer to it. Quotes delimit names and permit spaces.

1: CAPABILITY has no arguments; IMAP4rev1, IDLE, and OBJECTID advertise features.
2: STATUS "INBOX" names a mailbox explicitly; (MESSAGES RECENT UNSEEN) asks for total,
protocol-recent-arrival, and unread counts. `8`, `0`, and `2` are the returned counts.
3: UID FETCH 101 uses a mailbox identifier, not the 101st position. (UID FLAGS) asks
for identifier and state; * `2` `FETCH` reports current position `2`, `UID` `101`, and `\Seen`
(read). Positions can shift while UIDs stay stable within a mailbox/`UIDVALIDITY`.
4: IDLE has no arguments. The + continuation means the server is ready for the
long-running wait; * `9` EXISTS announces nine messages. `DONE` has no tag because it
ends that pending `IDLE` exchange; the server's `A004` `OK` completes the original command.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative inputs and current mappings; server text and identifiers may vary.

Illustrative independent exchanges; `C:`/`S:` are direction labels, not wire bytes.
These show the parsed data flow, not complete session transcripts.

1. Discover capabilities after connect
Plain English: Ask for supported feature tokens; this command has no arguments and selects
no folder.
capabilities becomes a set of three tokens; this is feature discovery, not login.

2. Read counts without changing the working mailbox
Plain English: Read INBOX's total, protocol-recent, and unread counts without changing the
working mailbox.
status returns messageCount `8`, recentCount `0`, unseenCount `2`. Unrequested fields stay nil.

3. Fetch by UID after selecting a mailbox
Plain English: Read the identifier and flags of `UID` `101` in the selected mailbox, not
position `101`.
The batch result key is sequence number `2`; Message.uid is `101`. No envelope/body was
supplied by this attribute set. The single-message overload returns the value or
throws when the batch is empty.

4. Consume changes during IDLE
Plain English: Start waiting for server changes to the selected mailbox; there are no
arguments.
Plain English: End the already pending `IDLE` command; `DONE` is a continuation response with
no new command tag.
The stream yields status(messageCount: `9`), then finishes when `IDLE` completes.
A transport failure is not itself a typed IdleEvent with every error detail.

The TLS bootstrap currently ignores requested plaintext/`STARTTLS` modes. Some valid
unsolicited payloads are rejected by the shared void handler; execute then reports
a command failure even if the server has already changed mailbox state.

## References

- [RFC 2177, section 3](https://www.rfc-editor.org/rfc/rfc2177.html#section-3)
- [RFC 2342](https://www.rfc-editor.org/rfc/rfc2342.html)
- [RFC 3501, section 6.1.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.1.2)
- [RFC 3501, section 6.1.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.1.3)
- [RFC 3501, section 6.2.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.2.3)
- [RFC 3501, section 6.3.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.1)
- [RFC 3501, section 6.3.10](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.10)
- [RFC 3501, section 6.3.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.2)
- [RFC 3501, section 6.3.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.3)
- [RFC 3501, section 6.3.4](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.4)
- [RFC 3501, section 6.3.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.5)
- [RFC 3501, section 6.3.6](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.6)
- [RFC 3501, section 6.3.7](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.7)
- [RFC 3501, section 6.3.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.8)
- [RFC 3501, section 6.4.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.2)
- [RFC 3501, section 6.4.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.3)
- [RFC 3501, section 6.4.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.5)
- [RFC 3501, section 6.4.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.8)
- [RFC 3691](https://www.rfc-editor.org/rfc/rfc3691.html)
- [RFC 4616](https://www.rfc-editor.org/rfc/rfc4616.html)
- [RFC 4959](https://www.rfc-editor.org/rfc/rfc4959.html)
- [SwiftNIO IMAP](https://github.com/apple/swift-nio-imap)
- [SwiftNIO SSL](https://github.com/apple/swift-nio-ssl)
