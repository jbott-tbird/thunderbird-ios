// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

/// ## Swift usage
///
/// ```swift
/// let server = Server(
///     .tls,
///     authentication: .plain("demo", password: "fictional-password"),
///     hostname: "imap.example.test",
///     port: 993
/// )
/// let endpoint = server.description
/// ```
///
/// Configure a fictional endpoint and optional default credentials without connecting or
/// authenticating. The actual client bootstrap currently always uses implicit TLS.
///
/// ## Purpose
///
/// The IMAP endpoint, requested connection security, and optional login credentials.
///
/// ## Overview
///
/// Use this to configure a client before connecting, optionally deferring credentials
/// until the authentication step. Hostname and port identify the transport endpoint;
/// the hostname is also supplied to TLS for server-name handling. The description shows
/// only hostname:port rather than credentials.
///
/// ## Protocol context
///
/// RFC 8314 describes implicit TLS for IMAP, conventionally on port 993; RFC 2595 describes
/// `STARTTLS` on an initially clear connection. Those are different transport handshakes.
/// See [RFC 2595](https://www.rfc-editor.org/rfc/rfc2595.html) for the upgrade exchange.
/// Although this model stores all security choices, the present bootstrap always inserts
/// a TLS handler and does not implement the requested `STARTTLS` or plaintext alternative.
///
/// The current client transport always uses implicit TLS, irrespective of the stored security mode.
/// See [RFC 8314, section 3.2](https://www.rfc-editor.org/rfc/rfc8314.html#section-3.2).

public struct Server: CustomStringConvertible, Equatable, Sendable {
    /// The requested security mode; the current bootstrap always installs implicit TLS.

    public let connectionSecurity: ConnectionSecurity

    /// The default credentials, or `nil` when supplied later.

    public let authentication: Authentication?

    /// The connection hostname used for DNS resolution and TLS verification.

    public let hostname: String

    /// The server TCP port, normally 993 for implicit TLS.

    public let port: Int

    /// Creates an IMAP endpoint configuration.
    ///
    /// - Parameters:
    ///   - connectionSecurity: The requested mode; defaults to implicit TLS.
    ///   - authentication: Optional credentials used when authentication is requested.
    ///   - hostname: The server DNS name used for connection and TLS verification.
    ///   - port: The server port; defaults to 993 for implicit TLS.

    public init(
        _ connectionSecurity: ConnectionSecurity = .tls,
        authentication: Authentication? = nil,
        hostname: String,
        port: Int = 993
    ) {
        self.connectionSecurity = connectionSecurity
        self.authentication = authentication
        self.hostname = hostname
        self.port = port
    }

    // MARK: CustomStringConvertible
    /// The endpoint rendered as hostname:port.

    public var description: String { "\(hostname):\(port)" }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Models-Server
/// }
///
/// ## Walkthrough
///
/// ### Examples in context
///
/// The following is the concrete input or protocol illustration discussed below; configuration and
/// buffer examples are not complete IMAP conversations.
///
/// ```swift
/// Server(.tls, hostname: "imap.example.test")
/// Server(.startTLS, hostname: "imap.example.test", port: 143)
/// ```
///
///
/// ### Reading the syntax
///
/// Server(...) is Swift configuration syntax, not a line of IMAP protocol. The hostname
/// is the network endpoint; port `993` conventionally starts TLS immediately, while port `143`
/// can support a later `STARTTLS` upgrade. A TCP port is not a mailbox number or message `UID`.
/// Double quotes here delimit Swift strings containing the hostname.
///
/// A mailbox is a server container usually displayed as a folder. Constructing Server
/// does not list or select one, and does not log in. The eventual selected mailbox is
/// chosen by `SELECT` or `EXAMINE` after connecting/authenticating. The security examples
/// below distinguish requested settings from this implementation's actual handshake.
///
/// ### Results and implementation notes
///
/// Illustrative inputs and current mappings; identifiers and server text may vary.
///
/// Configuration: Server(.tls, hostname: `"imap.example.test"`)
/// Values: port `993`, authentication nil, description imap.example.test:`993`.
/// Connecting does not authenticate automatically; credentials may be supplied later.
///
/// Configuration: Server(.startTLS, hostname: `"imap.example.test"`, port: `143`)
/// Stored intent: `STARTTLS`. Current behavior: bootstrap still inserts immediate TLS;
/// there is no plaintext greeting followed by a `STARTTLS` command in this implementation.
///
/// Capabilities and mailboxes are later server responses, not properties discovered
/// while constructing Server. This model does not parse a server greeting.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
