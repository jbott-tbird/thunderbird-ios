# IdleEvent walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with IdleEvent.

## Code connection

This walkthrough documents ``IdleEvent`` in `Core/Sources/IMAP/Enums/IdleEvent.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
S: * 9 EXISTS              -> status with messageCount 9 and other counters absent
S: * 0 RECENT              -> status with recentCount 0, not an absent update
S: * 2 EXPUNGE             -> expunge(2); positions above 2 shift down
S: * 3 FETCH (FLAGS (\Seen)) -> fetch(3, [flags containing Seen])
S: * BYE Session ended     -> bye("Session ended")
```


### Reading the syntax

These are server updates for the selected working mailbox (the folder-like message
container previously opened with `SELECT`/`EXAMINE`). They are not commands for the client
to send back. EXISTS `9` means a total count; `RECENT` `0` means zero protocol-recent arrivals,
not zero unread messages. `EXPUNGE` `2` means current position `2` was removed.

In * `3` `FETCH` (`FLAGS` (`\Seen`)), `3` is a current position, and the nested parentheses
list the Seen/read system flag. A backslash marks a system flag. Positions shift
after `EXPUNGE`, while a `UID` is stable for its mailbox/`UIDVALIDITY`; this flag-only update
does not supply a `UID`. `BYE` explains that the session is ending. The arrows map wire
updates into Swift enum values and are not part of the protocol.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative inputs and current mappings; identifiers and server text may vary.

Input -> event mapping (`C:`/`S:` prefixes are explanatory):

A `FETCH` prefix is always a sequence number, even when components include a `UID`.
Apply only supplied fields from a partial status update; nil does not mean zero.
`NOOP` combines its count changes into a final status event, whereas `IDLE` can yield
separate status events immediately. These examples are updates, not a full inbox.

## References

- [RFC 2177](https://www.rfc-editor.org/rfc/rfc2177.html)
- [RFC 3501, section 7](https://www.rfc-editor.org/rfc/rfc3501.html#section-7)
