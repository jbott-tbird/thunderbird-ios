# InternetMessageDate walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with InternetMessageDate.

## Code connection

This walkthrough documents ``InternetMessageDate`` in `Core/Sources/IMAP/Models/InternetMessageDate.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

The following is the concrete input or protocol illustration discussed below; configuration and buffer examples are not complete IMAP conversations.

```text
Date: Tue, 03 Nov 2026 12:30:00 +0000
```


### Reading the syntax

These examples are values from a message's Date header rather than IMAP commands.
Tue names the weekday, `03` the day, Nov the month, `2026` the year, and `12:30:00` the
`24`-hour local time. A numeric +HHMM zone gives hours/minutes east of GMT; a minus
sign gives time west of GMT. `+0000` is GMT, `+0200` is two hours ahead, and `+0530` is
five hours thirty minutes ahead. Parenthesized UTC is a trailing textual comment.

This header date belongs to the message, not to the selected mailbox/folder's state.
`INTERNALDATE` is a separately fetched server-maintained date. The multiplication
examples below show a conversion bug in the helper, not a different IMAP zone syntax.

### Results and implementation notes

Illustrative inputs and current mappings; identifiers and server text may vary.

Header text: `Tue, 03 Nov 2026 12:30:00 +0000`
Mapping: the MIME formatter parses the instant and the helper extracts a GMT zone.
Formatting uses the stored zone; it need not preserve the input's exact punctuation.

Zone token `+0200` -> `200` * `36` = `7200` seconds (correct for two whole hours).
Zone token `+0530` -> `530` * `36` = `19080` seconds; correct HHMM conversion would be `19800`.
The latter illustrates the current helper's offset limitation, not a valid conversion.

Trailing `+0000` (UTC) -> the final token UTC is used for the display zone.
Unknown final token -> MIMEError.dateNotDecoded; no InternetMessageDate is returned.
The Date header can differ from the server's separately fetched `INTERNALDATE`.

## References

- [RFC 5322, section 3.3](https://www.rfc-editor.org/rfc/rfc5322.html#section-3.3)
