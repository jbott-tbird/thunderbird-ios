# AuthenticateCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with AuthenticateCommand.

## Code connection

This walkthrough documents ``AuthenticateCommand``, ``AuthenticateHandler`` in `Core/Sources/IMAP/Commands/AuthenticateCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 AUTHENTICATE PLAIN AGRlbW8Ac2VjcmV0
S: * CAPABILITY IMAP4rev1 IDLE
S: A001 OK Authenticated
```

#### Example 2

```imap
C: A001 AUTHENTICATE PLAIN AGRlbW8Ac2VjcmV0
S: A001 NO Authentication failed
```


### Reading the syntax

`AUTHENTICATE` starts a SASL login. `PLAIN` is the mechanism argument; the final base64
word is its initial response, carrying empty authorization identity, username demo,
and password secret separated by NUL bytes before encoding. Base64 is transport
encoding, not encryption; this example assumes TLS and `SASL-IR` support.

No mailbox (folder-like container) is selected by logging in. The untagged `CAPABILITY`
list advertises features available in the session: `IMAP4rev1` is the base protocol and
`IDLE` supports change notifications. A tagged `OK` says authentication succeeded; `NO`
says the login attempt failed. The server text is an explanation, not another credential.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Log in with the `PLAIN` mechanism; the last argument encodes the fictional
credentials described above.

The base64 payload represents NUL + demo + NUL + secret (fictional credentials).
Result: capabilities `IMAP4rev1` and `IDLE` from the untagged list.
The handler also reads capabilities from the tagged `OK` response code. If the server
omits capabilities from both responses, the handler returns an empty array.

For the rejected `PLAIN` attempt, IMAPClient.authenticate tries `LOGIN`. A rejected
OAuth token surfaces as `IMAPError.authenticationFailed`, with the decoded server challenge when available.

## References

- [RFC 3501, section 6.2.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.2.2)
- [RFC 4959](https://www.rfc-editor.org/rfc/rfc4959.html)
