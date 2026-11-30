# Server walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with Server.

## Code connection

This walkthrough documents ``Server`` in `Core/Sources/IMAP/Models/Server.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

The following is the concrete input or protocol illustration discussed below; configuration and buffer examples are not complete IMAP conversations.

```swift
Server(.tls, hostname: "imap.example.test")
Server(.startTLS, hostname: "imap.example.test", port: 143)
```


### Reading the syntax

Server(...) is Swift configuration syntax, not a line of IMAP protocol. The hostname
is the network endpoint; port `993` conventionally starts TLS immediately, while port `143`
can support a later `STARTTLS` upgrade. A TCP port is not a mailbox number or message `UID`.
Double quotes here delimit Swift strings containing the hostname.

A mailbox is a server container usually displayed as a folder. Constructing Server
does not list or select one, and does not log in. The eventual selected mailbox is
chosen by `SELECT` or `EXAMINE` after connecting/authenticating. The security examples
below distinguish requested settings from this implementation's actual handshake.

### Results and implementation notes

Illustrative inputs and current mappings; identifiers and server text may vary.

Configuration: Server(.tls, hostname: `"imap.example.test"`)
Values: port `993`, authentication nil, description imap.example.test:`993`.
Connecting does not authenticate automatically; credentials may be supplied later.

Configuration: Server(.startTLS, hostname: `"imap.example.test"`, port: `143`)
Stored intent: `STARTTLS`. Current behavior: bootstrap still inserts immediate TLS;
the client uses implicit TLS for this setting.

Configuration: `Server(.none, hostname: "imap.example.test", port: 143)`
The client starts IMAP on a plaintext connection.

Capabilities and mailboxes are later server responses, not properties discovered
while constructing Server. This model does not parse a server greeting.

## References

- [RFC 2595](https://www.rfc-editor.org/rfc/rfc2595.html)
- [RFC 8314, section 3.2](https://www.rfc-editor.org/rfc/rfc8314.html#section-3.2)
