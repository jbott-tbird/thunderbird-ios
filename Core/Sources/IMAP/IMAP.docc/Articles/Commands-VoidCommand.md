# VoidCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with VoidCommand.

## Code connection

This walkthrough documents ``VoidCommand``, ``VoidResultHandler`` in `Core/Sources/IMAP/Commands/VoidCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 UNSELECT
S: A001 OK UNSELECT completed
```

#### Example 2

```imap
C: A002 EXPUNGE
S: * 2 EXPUNGE
S: A002 OK EXPUNGE completed
```

#### Example 3

```imap
C: A003 LOGOUT
S: * BYE Logging out
S: A003 OK LOGOUT completed
```


### Reading the syntax

`UNSELECT`, `EXPUNGE`, and `LOGOUT` take no arguments here. `UNSELECT` releases the working
mailbox without removing Deleted messages. `EXPUNGE` permanently removes messages marked
`\Deleted` from the selected mailbox (the folder-like message container currently open).
`LOGOUT` ends the session with the server, rather than merely closing a folder view.

* `2` `EXPUNGE` reports removal of current position `2`; higher positions shift down.
That number is not a `UID`. * `BYE` is an untagged notice that the session is ending;
its words explain why. A tagged `OK` completes its matching command. Void is the
Swift return type for no payload, not a word sent to the server. The existing notes
below explain the shared handler's limitations with these otherwise valid replies.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; text and identifiers vary by server.

Plain English: Release the selected mailbox without expunging messages marked Deleted;
there are no arguments.
Result: Void; no mailbox or message object is decoded.

Plain English: Permanently remove Deleted messages from the selected mailbox; there are no
arguments.
Protocol meaning: message `2` was removed. Current handler: the untagged message
response is unexpected, so the client can report failure after the removal occurred.

Plain English: End the server session; there are no arguments and this is not just leaving
a mailbox view.
The shared conditional-status handling can resolve on `BYE` before the tagged `OK`.
It does not return the `BYE` text or wait for channel shutdown as a result value.
