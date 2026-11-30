# ListCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with ListCommand.

## Code connection

This walkthrough documents ``ListCommand``, ``ListHandler`` in `Core/Sources/IMAP/Commands/ListCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 LIST "" "*" RETURN (SUBSCRIBED STATUS (MESSAGES RECENT UNSEEN))
S: * LIST (\Subscribed \HasNoChildren) "/" "INBOX"
S: * STATUS "INBOX" (MESSAGES 8 RECENT 0 UNSEEN 2)
S: * LIST (\HasNoChildren) "/" "Archive"
S: A001 OK LIST completed
```


### Reading the syntax

`LIST` discovers mailbox names: IMAP mailboxes are the containers apps usually show
as folders. In `LIST` `""` `"*"`, `""` is an empty reference/root name and `"*"` is the pattern.
Within this pattern, * matches across hierarchy levels; % would match within one
level. This wildcard is different from the leading * on untagged server responses.
Quotes delimit names/patterns and allow spaces; the quotation marks are not name bytes.

`RETURN` (...) asks for extra information. `SUBSCRIBED` requests subscription attributes;
it does not restrict results to subscribed folders. `STATUS` (...) requests mailbox counts:
`MESSAGES` total, `RECENT` protocol-recent arrivals, `UNSEEN` unread. Nested parentheses
associate those fields with `STATUS` rather than with the top-level option list.

In * `LIST` (`\Subscribed` `\HasNoChildren`) `"/"` `"INBOX"`, attributes come first, then the
hierarchy delimiter /, then the name INBOX. `\Subscribed` is a folder subscription marker;
`\HasNoChildren` says it has no child folders. `\Noselect` would mark a hierarchy node
that cannot be opened for messages. These are mailbox attributes, not message flags.
With delimiter /, Work/Projects represents Projects under Work; other servers may
use a dot or `NIL` for no hierarchy. * `STATUS` carries counts for the named mailbox.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: List names across the hierarchy from the empty reference, with subscription
markers and mailbox counts. This example assumes the server advertises both `LIST-EXTENDED`
and `LIST-STATUS`. Without `LIST-EXTENDED`, the client sends a plain `LIST`. With only
`LIST-EXTENDED`, it requests subscription attributes.

Result: two tuples. INBOX has an associated MailboxStatus; Archive's status is nil
in this illustrative response. The / character is the server hierarchy delimiter.
`RETURN` (`SUBSCRIBED`) adds attributes; Archive need not be subscribed to appear.
A nonselectable hierarchy container may carry `\Noselect` rather than message counts.

## References

- [RFC 3501, section 6.3.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.8)
- [RFC 5258](https://www.rfc-editor.org/rfc/rfc5258.html)
- [RFC 5819](https://www.rfc-editor.org/rfc/rfc5819.html)
