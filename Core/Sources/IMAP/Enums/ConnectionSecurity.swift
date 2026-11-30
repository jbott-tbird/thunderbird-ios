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
/// This configures implicit TLS. Choose `.none` to open a plaintext connection.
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
/// TLS handshake starts as soon as the socket connects. The client uses implicit TLS for
/// `.tls` and `.startTLS`, and opens a plaintext connection for `.none`.
/// See [RFC 2595](https://www.rfc-editor.org/rfc/rfc2595.html) for `STARTTLS` and
/// [RFC 8314](https://www.rfc-editor.org/rfc/rfc8314.html) for implicit TLS.

public enum ConnectionSecurity: String, Codable, CaseIterable, CustomStringConvertible, Identifiable, Sendable {
    /// Represents a STARTTLS setting. The client currently opens it with implicit TLS.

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
/// The bootstrap uses implicit TLS for `.tls` and `.startTLS`. With `.none`, IMAP begins on a plaintext
/// connection.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
