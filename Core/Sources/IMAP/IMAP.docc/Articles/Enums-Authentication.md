# Authentication walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with Authentication.

## Code connection

This walkthrough documents ``Authentication`` in `Core/Sources/IMAP/Enums/Authentication.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
S: * CAPABILITY IMAP4rev1 AUTH=PLAIN SASL-IR
```


### Reading the syntax

Authentication.plain(...) is a Swift value supplying username and password, not an
IMAP command itself. The `PLAIN` SASL payload has three NUL-separated fields; NUL is
byte zero, not the printed letters N-U-L. Base64 makes these bytes printable but does
not encrypt them. TLS supplies confidentiality for this example's fictional secret.

In * `CAPABILITY`, `IMAP4rev1` names the base protocol, `AUTH=PLAIN` advertises the mechanism,
and `SASL-IR` permits sending the initial response on `AUTHENTICATE`'s command line.
= separates an advertised feature from its parameter, not a password assignment.
Authentication logs into the account; it does not open a mailbox (the folder-like
message container) or select a message by sequence number/`UID`.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative inputs and current mappings; identifiers and server text may vary.

Value: Authentication.plain(`"demo"`, password: `"secret"`) (fictional credentials).
Mechanism: `PLAIN`. User: demo. Raw initial bytes: NUL + demo + NUL + secret.
Wire base64 for those bytes: AGRlbW8Ac2VjcmV0. Description omits the password.

These tokens advertise availability; they do not contain a password or prove login.
A later tagged `OK` or `NO` determines whether the authentication attempt succeeded.

Authentication.xoauth2(`"demo"`, token: `"fictional-token"`) selects `XOAUTH2` as a model
value, but IMAPClient rejects this unimplemented path. Directly accessing its
initialResponse currently terminates through fatalError rather than returning bytes.

## References

- [Gmail XOAUTH2 protocol](https://developers.google.com/workspace/gmail/imap/xoauth2-protocol)
- [RFC 4616, section 2](https://www.rfc-editor.org/rfc/rfc4616.html#section-2)
- [RFC 4959](https://www.rfc-editor.org/rfc/rfc4959.html)
