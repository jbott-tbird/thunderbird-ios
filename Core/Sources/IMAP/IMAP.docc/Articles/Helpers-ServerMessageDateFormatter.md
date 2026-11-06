# ServerMessageDateFormatter walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with ServerMessageDateFormatter.

## Code connection

This walkthrough documents ``ServerMessageDateFormatter`` in `Core/Sources/IMAP/Helpers/ServerMessageDateFormatter.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

The following is the concrete input or protocol illustration discussed below; configuration and buffer examples are not complete IMAP conversations.

```imap
"03-Nov-2026 12:30:00 +0000"
```


### Reading the syntax

These are date values inside IMAP data, not full client commands. The surrounding
quotes delimit one protocol string. In `03`-Nov`-2026` `12:30:00` `+0000`, `03` is the day,
Nov the month, `2026` the year, `12:30:00` the `24`-hour time, and `+0000` the numeric zone.
`+0200` means local time two hours ahead of GMT, so `12:30` there is `10:30` GMT.

`INTERNALDATE` is the server-maintained date of a message in a mailbox (folder-like
container); the message header's Date is a different value. The examples compare
what the protocol time means with this helper's actual conversion limitation.
The Swift formatter pattern is configuration text, not a command sent to the server.

### Results and implementation notes

Illustrative input and mapping; server text and identifiers can vary.

These month-name examples assume an English formatter locale; the helper does not
explicitly fix its locale.

Input server text: `"03-Nov-2026 12:30:00 +0000"`
Result: a Foundation Date interpreted as `2026-11-03` at `12:30:00` GMT.
Formatting that instant returns `03`-Nov`-2026` `12:30:00` `+0000` without outer quotes.

Input: `"03-Nov-2026 12:30:00 +0200"`
Protocol meaning: `10:30` GMT. Current helper drops `+0200` and interprets `12:30` GMT;
this illustrates a parser limitation, not a correct offset conversion.

Input: not-a-date
Result: MIMEError.dateNotDecoded after normalization; no Date is returned.
The String.serverMessageDate tuple is a pattern and suffix, not fetched server data.

## References

- [RFC 3501, section 9](https://www.rfc-editor.org/rfc/rfc3501.html#section-9)
