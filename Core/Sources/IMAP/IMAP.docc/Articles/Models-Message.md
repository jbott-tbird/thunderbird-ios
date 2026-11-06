# Message walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with Message.

## Code connection

This walkthrough documents ``MessageSet``, ``Message`` in `Core/Sources/IMAP/Models/Message.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
S: * 2 FETCH (UID 101 FLAGS (\Seen))
```


### Reading the syntax

The selected mailbox is the working server message container, usually shown as a
folder. In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `FETCH` supplies data about position `2`;
`UID` `101` identifies the message within that mailbox/`UIDVALIDITY`, and `\Seen` means read.
Parentheses group fields and the nested flag list. Positions can shift after expunges;
UIDs are not the same as the message's header Message-ID or array indexes.

The later flags([]), envelope(...), and bodyStructure notes describe Swift component
values, not additional wire commands. An empty flags collection removes earlier flags
when merged; an absent component leaves its earlier field untouched. A body structure
is a map of MIME parts, not those parts' actual bytes. `NIL` `THREADID` means the server
did not supply an `OBJECTID` thread identifier; it is not a thread named `NIL`.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative inputs and current mappings; identifiers and server text may vary.

Mapping: MessageSet key `2`, Message.uid `101`, flags containing Seen, default empty
envelope, and nil body. No complete header summary is implied by a flag-only fetch.

A later flags([]) component replaces the flag set with an empty set.
A later envelope(...) component replaces header metadata but leaves the `UID` intact.
A bodyStructure component alone does not populate Body; complete MIME bytes are needed
for that decoder path. Undecodable body bytes leave body nil.

Two flags components with different payloads compare equal because id is flags.
Body-part identity also includes its section selector, but excludes byte contents.
MessageSet.messages sorts by dictionary keys: keys `5` and `2` produce message order `2`, `5`.
A `NIL` `OBJECTID` `THREADID` produces no thread component, so an existing threadID is retained.

## References

- [Gmail IMAP extensions](https://developers.google.com/workspace/gmail/imap/imap-extensions)
- [RFC 3501, section 7.4.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-7.4.2)
- [RFC 8474](https://www.rfc-editor.org/rfc/rfc8474.html)
