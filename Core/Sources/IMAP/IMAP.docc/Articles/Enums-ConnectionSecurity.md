# ConnectionSecurity walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with ConnectionSecurity.

## Code connection

This walkthrough documents ``ConnectionSecurity`` in `Core/Sources/IMAP/Enums/ConnectionSecurity.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

The following is the concrete input or protocol illustration discussed below; configuration and buffer examples are not complete IMAP conversations.

```imap
C: A001 STARTTLS
S: A001 OK Begin TLS negotiation
```


### Reading the syntax

These are Swift enum values and their stored strings, not mailbox names or server
responses. `STARTTLS` is also the protocol command used to upgrade an existing clear
connection; it has no arguments. The server's tagged `OK` permits the TLS handshake
to begin, rather than meaning that a mailbox was opened or a message fetched.

An IMAP mailbox is the server container shown as a folder. Transport security is
established before ordinary authenticated mailbox operations. A clear greeting is a
server introduction; implicit TLS encrypts the channel before that greeting. The
arrows below indicate conceptual event order, not literal bytes sent as one line.

### Results and implementation notes

Illustrative inputs and current mappings; identifiers and server text may vary.

Case/raw string mappings:
  startTLS -> `STARTTLS`
  tls      -> SSL/TLS
  none     -> none
The same raw strings supply description, id, and Codable's enum representation.
ssl resolves to the tls case rather than a separate wire protocol choice.

Conceptual `STARTTLS` exchange: clear greeting -> `STARTTLS` command -> TLS handshake.
Conceptual implicit TLS exchange: TLS handshake -> encrypted IMAP greeting.
These are protocol illustrations; the current bootstrap always uses the second path,
including when the stored configuration requests startTLS or none.

## References

- [RFC 2595](https://www.rfc-editor.org/rfc/rfc2595.html)
- [RFC 8314](https://www.rfc-editor.org/rfc/rfc8314.html)
