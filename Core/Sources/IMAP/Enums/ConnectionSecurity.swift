// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

/// ## Swift usage
///
/// ```swift
/// let security: ConnectionSecurity = .tls
/// let server = Server(security, hostname: "imap.example.test")
/// ```
///
/// This requests implicit TLS in the configuration. The current client bootstrap always installs TLS,
/// including when another stored mode is chosen.
///
/// ## Purpose
///
/// The requested transport security mode stored in a server configuration.
///
/// ## Overview
///
/// Use these values to represent a requested transport mode in account configuration
/// and settings. Codable preserves the raw strings, while id and description use those
/// same values for selection and display. ssl is a compatibility alias for tls.
///
/// ## Protocol context
///
/// RFC 2595 describes the `STARTTLS` upgrade; RFC 8314 describes implicit TLS, where the
/// TLS handshake starts as soon as the socket connects. none represents no transport
/// protection. These values express configuration intent only: the current IMAPClient
/// pipeline always starts TLS rather than switching its behavior for each case.
///
/// The current IMAP client bootstrap always uses implicit TLS.
/// See [RFC 2595](https://www.rfc-editor.org/rfc/rfc2595.html) for `STARTTLS` and
/// [RFC 8314](https://www.rfc-editor.org/rfc/rfc8314.html) for implicit TLS.

public enum ConnectionSecurity: String, Codable, CaseIterable, CustomStringConvertible, Identifiable, Sendable {
    /// Requests upgrading a plaintext connection using `STARTTLS`.

    case startTLS = "STARTTLS"

    /// Requests TLS from the beginning of the connection.

    case tls = "SSL/TLS"

    /// Requests an unencrypted connection.

    case none

    /// An alias for implicit TLS.

    public static var ssl: Self { .tls }

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String { rawValue }

    // MARK: Identifiable
    /// The stable identity string for this value.

    public var id: String { rawValue }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Enums-ConnectionSecurity
/// }
///
/// ## Walkthrough
///
/// ### Examples in context
///
/// The following is the concrete input or protocol illustration discussed below; configuration and
/// buffer examples are not complete IMAP conversations.
///
/// ```imap
/// C: A001 STARTTLS
/// S: A001 OK Begin TLS negotiation
/// ```
///
///
/// ### Reading the syntax
///
/// These are Swift enum values and their stored strings, not mailbox names or server
/// responses. `STARTTLS` is also the protocol command used to upgrade an existing clear
/// connection; it has no arguments. The server's tagged `OK` permits the TLS handshake
/// to begin, rather than meaning that a mailbox was opened or a message fetched.
///
/// An IMAP mailbox is the server container shown as a folder. Transport security is
/// established before ordinary authenticated mailbox operations. A clear greeting is a
/// server introduction; implicit TLS encrypts the channel before that greeting. The
/// arrows below indicate conceptual event order, not literal bytes sent as one line.
///
/// ### Results and implementation notes
///
/// Illustrative inputs and current mappings; identifiers and server text may vary.
///
/// Case/raw string mappings:
///   startTLS -> `STARTTLS`
///   tls      -> SSL/TLS
///   none     -> none
/// The same raw strings supply description, id, and Codable's enum representation.
/// ssl resolves to the tls case rather than a separate wire protocol choice.
///
/// Conceptual `STARTTLS` exchange: clear greeting -> `STARTTLS` command -> TLS handshake.
/// Conceptual implicit TLS exchange: TLS handshake -> encrypted IMAP greeting.
/// These are protocol illustrations; the current bootstrap always uses the second path,
/// including when the stored configuration requests startTLS or none.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
