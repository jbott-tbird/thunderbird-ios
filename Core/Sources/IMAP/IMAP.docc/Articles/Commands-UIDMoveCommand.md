# UIDMoveCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with UIDMoveCommand.

## Code connection

This walkthrough documents ``UIDMoveCommand`` in `Core/Sources/IMAP/Commands/UIDMoveCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 UID MOVE 101 "Archive"
S: * 2 EXPUNGE
S: A001 OK UID MOVE completed
```

#### Example 2

```imap
C: A001 UID MOVE 101 "Archive"
S: A001 NO [TRYCREATE] Destination missing
```


### Reading the syntax

A mailbox is IMAP's folder-like message container. Assume the source is selected.
`UID MOVE 101` `"Archive"` transfers the message whose `UID` is `101` to the destination
named Archive and removes its source instance. `101` is not the 101st visible message.
The quoted name is one argument, and quotes are not stored as part of the name.

A `UID` is stable within a mailbox while `UIDVALIDITY` stays the same. A sequence number
is the message's current position and can shift. The response * `2` `EXPUNGE` reports
position `2` disappearing, even though the command addressed `UID` `101`. `OK` confirms
completion; `NO` `[TRYCREATE]` says the destination is missing and suggests creating it,
not that the server automatically creates it.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Transfer `UID` `101` from the selected mailbox into Archive and remove its
source instance.

The request addresses `UID` `101`, but the `EXPUNGE` response identifies sequence number `2`.
The shared void handler currently rejects that untagged message-data response, so
this valid server exchange can produce a client-side failure after the move occurred.
Destination UIDs, if reported, are not returned by the wrapper.

Result: command failure; the destination is not created automatically.

## References

- [RFC 6851, section 3](https://www.rfc-editor.org/rfc/rfc6851.html#section-3)
