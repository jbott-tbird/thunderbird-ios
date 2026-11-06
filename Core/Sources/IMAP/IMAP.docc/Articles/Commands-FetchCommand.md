# FetchCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with FetchCommand.

## Code connection

This walkthrough documents ``FetchCommand``, ``FetchHandler`` in `Core/Sources/IMAP/Commands/FetchCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 FETCH 2 (UID FLAGS)
S: * 2 FETCH (UID 101 FLAGS (\Seen))
S: A001 OK FETCH completed
```


### Reading the syntax

Assume a mailbox (the message container shown as a folder) was selected earlier.
`FETCH` reads requested message data from that mailbox. The `2` argument is the current
second message, not `UID` `2`. Parentheses group the requested fields: `UID` asks for its
mailbox identifier and `FLAGS` asks for its state markers.

In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `2` is the response's sequence position, `101` is
the `UID`, and `\Seen` marks the message as read. A backslash identifies a system flag;
it is protocol text rather than a Swift escape here. An empty `FLAGS` () list would
mean no flags. A range such as `2:5` requests positions `2`, `3`, `4`, and `5` inclusive.
A body literal is a counted byte payload; its {n} prefix states the number of bytes,
which may contain line breaks and need not arrive in a single network buffer.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Read the second message's `UID` and flags in the selected mailbox; no body
text is requested.

Result: dictionary key `2` maps to a Message with uid `101` and the Seen flag.
The leading `2` is a sequence number, not a `UID`. Other fields retain defaults
because this request did not supply an envelope or body.

Streamed `BODY` data arrives as begin/byte-chunk/end callbacks. The handler accepts
body bytes only when their accumulated count equals the advertised literal size.
Unsupported attributes are skipped; a malformed body structure produces no component.

## References

- [RFC 3501, section 6.4.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.5)
