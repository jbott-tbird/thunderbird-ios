# Capability walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with Capability.

## Code connection

This walkthrough documents ``Capability`` in `Core/Sources/IMAP/Models/Capability.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 CAPABILITY
S: * CAPABILITY IMAP4rev1 IDLE AUTH=PLAIN STATUS=SIZE
S: A001 OK CAPABILITY completed
```


### Reading the syntax

`CAPABILITY` has no arguments and asks what features the server advertises. It does
not fetch messages or mailbox names. A mailbox is the message container normally
shown as a folder; capability discovery needs no selected working mailbox.

Each space-separated word after * `CAPABILITY` is one token: `IMAP4rev1` is the base
revision, `IDLE` enables pushed changes, `AUTH=PLAIN` advertises a SASL login mechanism,
and `STATUS=SIZE` advertises mailbox-size reporting. = joins a name and its parameter;
none of these tokens is an actual password, byte total, or message identifier.
The Swift constructor examples below test token representation, not new commands;
A=B=C is deliberately a model edge case rather than recommended IMAP feature syntax.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative inputs and current mappings; server text and identifiers may vary.

Plain English: Ask for supported feature tokens; this command has no arguments and selects
no folder.

Four Capability values are produced, not one value containing the entire line.
Token `AUTH=PLAIN` -> label AUTH, value `PLAIN`, rawValue `AUTH=PLAIN`.
Token `IDLE` -> label `IDLE`, value nil. `STATUS=SIZE` advertises a request, not a byte total.

Capability(rawValue: `""`) -> nil.
Capability(rawValue: `"A=B=C"`) -> accepted raw string; label A, value nil because the
split has more than two components. This is model behavior, not validated IMAP syntax.
An empty NIO capability parameter is reconstructed as a bare name, without =.
Token case is preserved; two differently cased raw strings compare differently here.
See More capability conversations below for longer feature combinations.


### More capability conversations

`C:` and `S:` identify client/server direction and are not transmitted. `A001` through
`A004` are arbitrary client-chosen tags echoed by completion replies. `CAPABILITY` has
no arguments: it asks which features are available, without choosing a mailbox.
A mailbox is the folder-like message container used for later message operations.
A leading `* CAPABILITY` introduces the untagged feature list; tagged `OK` confirms
that discovery completed. Space-separated tokens are features, not message records.
Each example below is an independent session; the final words are server prose.

`C:` marks data sent by the client; `S:` marks data received from the server.
These prefixes are explanatory and are not part of the actual IMAP data.
Each response below belongs to a separate example connection.

#### Basic protocol and authentication support

```text
C: A001 CAPABILITY
S: * CAPABILITY IMAP4rev1 AUTH=PLAIN
S: A001 OK CAPABILITY completed
```

`IMAP4rev1` advertises the baseline protocol. `AUTH=PLAIN` advertises an available
login mechanism; it does not contain credentials. `PLAIN` does not encrypt
credentials itself, so TLS must protect them in transit. The line beginning
with `"*"` carries the capability list. `A001` matches the client's command tag;
the final `OK` line confirms that the command succeeded.

#### Mailbox notifications and efficient flag synchronization

```text
C: A002 CAPABILITY
S: * CAPABILITY IMAP4rev1 IDLE CONDSTORE UIDPLUS
S: A002 OK CAPABILITY completed
```

`IDLE` allows mailbox change notifications. `CONDSTORE` supports fetching flag
changes since a saved version and detecting conflicting flag updates.
`UIDPLUS` reports assigned UIDs for `APPEND`/`COPY` and allows targeted expunges.
These tokens advertise features; this response contains no actual messages.

#### Stable identifiers, message previews, and mailbox size reporting

```text
C: A003 CAPABILITY
S: * CAPABILITY IMAP4rev1 OBJECTID PREVIEW STATUS=SIZE APPENDLIMIT=52428800
S: A003 OK CAPABILITY completed
```

`OBJECTID` supports `MAILBOXID`, `EMAILID`, and `THREADID` (which can be `NIL`).
`PREVIEW` supports fetching short message previews. `STATUS=SIZE` supports
requesting the total message size of a mailbox. `APPENDLIMIT=52428800`
advertises a maximum appended message size of 52,428,800 bytes (50 MiB).
The identifiers, previews, and mailbox sizes must be requested separately.

#### Gmail-specific features and an authentication optimization

```text
C: A004 CAPABILITY
S: * CAPABILITY IMAP4rev1 X-GM-EXT-1 AUTH=PLAIN SASL-IR
S: A004 OK CAPABILITY completed
```

`X-GM-EXT-1` advertises Gmail-specific labels, message/thread IDs, and search.
`SASL-IR` allows sending the first authentication response in the `AUTHENTICATE`
command itself, avoiding an extra exchange before sending that response.
This is a shortened example, not a complete Gmail capability list.

How individual tokens map to this type:
```text
rawValue "IDLE"                 -> label "IDLE",        value nil
rawValue "AUTH=PLAIN"           -> label "AUTH",        value "PLAIN"
rawValue "STATUS=SIZE"          -> label "STATUS",      value "SIZE"
rawValue "APPENDLIMIT=52428800"  -> label "APPENDLIMIT", value "52428800"
```
Each token becomes a separate Capability; the entire response line does not.

## References

- [Gmail IMAP extensions](https://developers.google.com/workspace/gmail/imap/imap-extensions)
- [IANA IMAP capability registry](https://www.iana.org/assignments/imap-capabilities/imap-capabilities.xhtml)
- [RFC 2177](https://www.rfc-editor.org/rfc/rfc2177.html)
- [RFC 3501, section 6.1.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.1.1)
- [RFC 3501, section 6.2.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.2.2)
- [RFC 4315](https://www.rfc-editor.org/rfc/rfc4315.html)
- [RFC 4959](https://www.rfc-editor.org/rfc/rfc4959.html)
- [RFC 7162, section 3.1](https://www.rfc-editor.org/rfc/rfc7162.html#section-3.1)
- [RFC 7889, section 3](https://www.rfc-editor.org/rfc/rfc7889.html#section-3)
- [RFC 8438](https://www.rfc-editor.org/rfc/rfc8438.html)
- [RFC 8474](https://www.rfc-editor.org/rfc/rfc8474.html)
- [RFC 8970](https://www.rfc-editor.org/rfc/rfc8970.html)
