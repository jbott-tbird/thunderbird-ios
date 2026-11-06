# FetchAttribute walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with FetchAttribute.

## Code connection

This walkthrough documents ``FetchAttribute`` in `Core/Sources/IMAP/Extensions/FetchAttribute.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

The following is the concrete input or protocol illustration discussed below; configuration and buffer examples are not complete IMAP conversations.

```imap
C: A001 FETCH 2 (UID FLAGS)
S: * 2 FETCH (UID 101 FLAGS (\Seen))
S: A001 OK FETCH completed
```


### Reading the syntax

`FETCH` reads requested fields of messages in the selected mailbox (folder-like
server container). `BODY.PEEK[HEADER]` asks for just headers; `BODY.PEEK[]` asks for the
entire message. PEEK avoids marking it read merely by retrieving those bytes.
Square brackets select a body section; `BODYSTRUCTURE` describes MIME part layout.

In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `2` is the current message position and `UID` `101`
is its stable identifier within the mailbox/`UIDVALIDITY`. Parentheses group fields
and the nested flag list; `\Seen` means read. Positions can shift after removals.
`ENVELOPE` means header metadata; `INTERNALDATE` means the server-maintained date.
`EMAILID`/`THREADID` are `OBJECTID` values; Gmail IDs/labels and `PREVIEW` need their own
advertised features. These request names describe what to fetch, not existing values.

In the server snippet below, the leading * marks an untagged data response,
not a wildcard or a success status. There is no completion tag in that excerpt.

### Results and implementation notes

Illustrative input and mapping; server text and identifiers can vary.

Preset header -> `BODY.PEEK[HEADER]` plus `BODYSTRUCTURE` and standard metadata.
Preset complete -> `BODY.PEEK[]` plus standard metadata; PEEK avoids changing Seen.

Capability set without extensions -> standard keeps `ENVELOPE`, `FLAGS`, `INTERNALDATE`,
and `UID`, and drops `EMAILID`, `THREADID`, Gmail IDs/labels, and `PREVIEW`.
With `OBJECTID` -> `EMAILID` and `THREADID` also remain.
With `X-GM-EXT-1` -> `X-GM-LABELS`, `X-GM-MSGID`, and `X-GM-THRID` also remain.
With `PREVIEW` -> the lazy preview request remains, though Message does not store it.

Example data response: `* 2 FETCH (UID 101 FLAGS (\Seen))`
FetchHandler produces a Message at key `2` with uid `101` and the Seen flag.
A requested field absent from a response does not become a synthetic field value.

## References

- [Gmail IMAP extensions](https://developers.google.com/workspace/gmail/imap/imap-extensions)
- [RFC 3501, section 6.4.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.5)
- [RFC 8474](https://www.rfc-editor.org/rfc/rfc8474.html)
- [RFC 8970](https://www.rfc-editor.org/rfc/rfc8970.html)
