# AuthenticationFailure walkthrough

Inspect the reason a server supplies when it rejects an OAuth token.

## Code connection

This walkthrough documents ``AuthenticationFailure`` in `Core/Sources/IMAP/Models/AuthenticationFailure.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Example

An OAUTHBEARER server may send this JSON payload in a continuation challenge:

```json
{"status":"invalid_token","scope":"example.scope"}
```

NIOIMAP decodes the IMAP challenge from base64. The authentication handler decodes the
JSON, replies to the challenge, and includes the resulting AuthenticationFailure in
`IMAPError.authenticationFailed` if the server then rejects the command with a tagged
`NO`. The failure is optional because a server can reject a credential without
sending a decodable challenge.

## References

- [RFC 7628, section 3.2.2](https://www.rfc-editor.org/rfc/rfc7628#section-3.2.2)
