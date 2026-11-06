# IdleHandler walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with IdleHandler.

## Code connection

This walkthrough documents ``IdleHandler`` in `Core/Sources/IMAP/Handlers/IdleHandler.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 IDLE
S: + idling
S: * 9 EXISTS
S: * 2 EXPUNGE
S: * 3 FETCH (FLAGS (\Seen))
```

#### Example 2

```imap
C: DONE
S: A001 OK IDLE completed
```

#### Example 3

```imap
S: * BYE Session ended
```


### Reading the syntax

Assume a mailbox (the server message container usually shown as a folder) was
selected before this excerpt. `IDLE` has no arguments and waits for changes there.
+ idling is a continuation: the server is ready to keep the command open, not done.
`DONE` is the client's continuation response ending that wait; it has no separate tag.

`9` EXISTS announces a total of nine messages. `2` `EXPUNGE` removes current position `2`,
shifting later positions. `3` `FETCH` after that refers to the then-current position `3`;
`FLAGS` (`\Seen`) means that message is read. Parentheses group flags; the backslash
marks a system flag. These positions are sequence numbers, not stable message UIDs.
`BYE` Session ended says the server is ending the connection. The tagged `OK` completes
`IDLE`; it is not a new-mail event or a command to fetch the ninth message.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative input and mapping; server text and identifiers can vary.

Illustrative session; `C:`/`S:` are explanatory prefixes, not wire bytes.
Plain English: Start waiting for server changes to the selected mailbox; there are no
arguments.
Plain English: End the already pending `IDLE` command; `DONE` is a continuation response with
no new command tag.

Stream events: status(messageCount: `9`), expunge(`2`), fetch(`3`, [flags containing Seen]).
The continuation response is not exposed as an IdleEvent. Tagged `OK` finishes the
stream and resolves the promise. Unlike `NOOP`, count events are yielded immediately.

The handler yields bye(`"Session ended"`), finishes the stream, and resolves its promise.
Streamed body bytes are not assembled by this handler; only supported simple `FETCH`
attributes become components.

## References

- [RFC 2177, section 3](https://www.rfc-editor.org/rfc/rfc2177.html#section-3)
