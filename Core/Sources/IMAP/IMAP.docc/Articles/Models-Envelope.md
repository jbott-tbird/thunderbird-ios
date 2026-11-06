# Envelope walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with Envelope.

## Code connection

This walkthrough documents ``Envelope`` in `Core/Sources/IMAP/Models/Envelope.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
S: * 2 FETCH (ENVELOPE ("Tue, 03 Nov 2026 12:30:00 +0000" "Meeting" (("Avery" NIL "avery" "example.test")) (("Avery" NIL "avery" "example.test")) (("Avery" NIL "avery" "example.test")) ((NIL NIL "sam" "example.test")) NIL NIL NIL "<m1@example.test>"))
```


### Reading the syntax

`FETCH` reads fields of a message in the selected mailbox, the folder-like server
container currently open. In * `2` `FETCH`, `2` is current position, not a `UID`. `ENVELOPE`
asks for structured header metadata, not body text; its outer parentheses contain
ten fields. The next paragraph lists their order so each `NIL` can be interpreted.

The date is quoted text; Meeting is the quoted subject. Address lists contain tuples:
(`"Avery"` `NIL` `"avery"` `"example.test"`) means display name Avery, no source route,
local address part avery, and domain example.test. The resulting address is
avery@example.test; this address-local-part use of mailbox is different from folder.
`NIL` marks absent data, not the literal word nil in a header. <m1@example.test> is a
message-header identifier, not a mailbox `UID`. Encoded subject words are header text
encoding, not commands or equality comparisons.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative inputs and current mappings; identifiers and server text may vary.

Illustrative complete `ENVELOPE` attribute inside a `FETCH` response:

Field order: date, subject, from, sender, reply-to, to, cc, bcc, in-reply-to, message-id.
Result: subject Meeting, parsed header date, Avery as author/sender/reply address,
sam@example.test as recipient, empty cc/bcc, nil inReplyTo, and the message ID value.
This attribute contains no message body.

Subject `=?UTF-8?Q?Ren=C3=A9?=` -> decoded subject René.
An absent/undecodable date -> date nil; the rest of the envelope is still created.
The String helper maps an absent message identifier to nil rather than generating one.

## References

- [RFC 2047](https://www.rfc-editor.org/rfc/rfc2047.html)
- [RFC 3501, section 7.4.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-7.4.2)
- [RFC 5322](https://www.rfc-editor.org/rfc/rfc5322.html)
