# MoveCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with MoveCommand.

## Code connection

This walkthrough documents ``MoveCommand`` in `Core/Sources/IMAP/Commands/MoveCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 MOVE 2 "Archive"
S: * 2 EXPUNGE
S: A001 OK MOVE completed
```

#### Example 2

```imap
C: A001 MOVE 2 "Archive"
S: A001 BAD Unknown command
```


### Reading the syntax

Assume a source mailbox (the folder currently open for message operations) was
selected earlier. `MOVE` `2` `"Archive"` transfers its current second message into the
mailbox named Archive. The quotes delimit the destination name, not a special folder
type. Unlike `COPY`, `MOVE` removes the source instance after transferring it.
`2` is a sequence position, not a `UID`; later positions shift when it is removed.

The untagged * `2` `EXPUNGE` means position `2` was removed from the selected mailbox.
It is a notification, not another command to perform the deletion. A final tagged
`OK` confirms completion; `BAD` Unknown command means `MOVE` was not accepted as supported.
The notes below explain why this implementation can reject the valid notification.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Transfer the selected mailbox's second message into Archive and remove its
source instance.

Protocol meaning: the source instance was removed and the message was transferred.
Current handler limitation: the untagged `EXPUNGE` is unexpected to VoidResultHandler,
so the operation can be reported as failed even though the server moved the message.
Do not infer that the server made no changes from that failure alone.

Possible response without `MOVE` support; no automatic `COPY`/`STORE` fallback is provided.

## References

- [RFC 6851, section 3](https://www.rfc-editor.org/rfc/rfc6851.html#section-3)
