// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import Foundation
import NIOCore
import NIOIMAPCore

/// ## Swift usage
///
/// ```swift
/// let credentials = Authentication.plain("demo", password: "fictional-password")
/// let mechanism = credentials.mechanism
/// let username = credentials.user
/// ```
///
/// This constructs credentials without authenticating. Pass them to Server or IMAPClient.authenticate
/// on a protected connection; use real credentials obtained by the application rather than these
/// fictional values.
///
/// ## Purpose
///
/// Credentials and mechanism selection for IMAP authentication.
///
/// ## Overview
///
/// Use this to pass credentials independently of the network connection, either on the
/// Server configuration or directly to IMAPClient.authenticate. It selects a SASL mechanism
/// and exposes the login name without exposing the secret in its description. The current
/// client supports `PLAIN` with a `LOGIN` fallback; merely constructing xoauth2 does not enable it.
///
/// ## Protocol context
///
/// RFC 4616 defines `PLAIN` as authorization identity, authentication identity, and password
/// separated by NUL bytes. It supplies no encryption; TLS protects the credential exchange.
/// RFC 4959 lets the initial response travel on `AUTHENTICATE` itself. Gmail defines `XOAUTH2`
/// separately, and this implementation has no encoder for that credential case.
/// See [RFC 4959](https://www.rfc-editor.org/rfc/rfc4959.html) for initial-response negotiation.
///
/// `PLAIN` payloads follow [RFC 4616, section
/// 2](https://www.rfc-editor.org/rfc/rfc4616.html#section-2).
/// `XOAUTH2` is modeled but its initial response encoder is not implemented.

public enum Authentication: CustomStringConvertible, Equatable, Sendable {
    /// The NIOIMAP SASL mechanism identifier.

    public typealias Mechanism = AuthenticationMechanism

    /// Username and password credentials for `PLAIN` or `LOGIN`.

    case plain(_ user: String, password: String)

    /// Username and OAuth access token credentials; client authentication is not yet implemented.

    case xoauth2(_ user: String, token: String)

    /// The SASL mechanism associated with these credentials.

    public var mechanism: Mechanism {
        switch self {
        case .plain: .plain
        case .xoauth2: .xOAuth2
        }
    }

    /// The account login name without its password or token.

    public var user: String {
        switch self {
        case .plain(let user, _), .xoauth2(let user, _): user
        }
    }

    /// - Warning: This property is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// The raw `PLAIN` SASL response: empty authorization identity, NUL, username, NUL, password.
    ///
    /// NIOIMAP handles wire encoding of these bytes. Access for `XOAUTH2` terminates with
    /// `fatalError` because that encoder is not implemented.
    /// See [RFC 4616, section 2](https://www.rfc-editor.org/rfc/rfc4616.html#section-2).

    var initialResponse: InitialResponse {
        get throws {
            switch self {
            case .plain(let user, let password):
                let data: Data = Data([0]) + Data(user.utf8) + Data([0]) + Data(password.utf8)
                return InitialResponse(ByteBuffer(bytes: data))
            case .xoauth2:
                fatalError("Authentication.initialResponse not implemented for case xoauth2")
            }
        }
    }

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String {
        "\(mechanism) \"\(user)\""
    }
}

/// ## Swift usage
///
/// ```swift
/// let mechanism = AuthenticationMechanism.xOAuth2
/// let label = mechanism.description
/// ```
///
/// The mechanism token can be compared with advertised authentication capabilities. Defining or
/// displaying it does not implement XOAUTH2 authentication, which this client currently rejects.
///
/// ## Purpose
///
/// Adds the `XOAUTH2` mechanism token and a readable mechanism name.
///
/// ## Overview
///
/// Use the xOAuth2 token when matching a server's `AUTH=XOAUTH2` capability, or use description
/// to render a mechanism name for diagnostics. Defining a token does not implement that
/// mechanism's challenge handling, OAuth token acquisition, or initial-response encoding.
///
/// Google's `XOAUTH2` protocol describes a SASL payload carrying a bearer access token.
/// It is a vendor mechanism, distinct from the password-based `PLAIN` format in RFC 4616.
///
/// See [Gmail XOAUTH2 protocol](https://developers.google.com/workspace/gmail/imap/xoauth2-protocol).

extension AuthenticationMechanism: @retroactive CustomStringConvertible {
    /// The Gmail `XOAUTH2` SASL mechanism token.

    public static let xOAuth2: Self = Self("XOAUTH2")!

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String { String(self) }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Enums-Authentication
/// }
///
/// ## Walkthrough
///
/// ### Examples in context
///
/// These are independent exchanges or response excerpts. Alternative replies are not successive
/// completions of one request. `C:` and `S:` label direction and are not wire bytes.
///
/// #### Example 1
///
/// ```imap
/// S: * CAPABILITY IMAP4rev1 AUTH=PLAIN SASL-IR
/// ```
///
///
/// ### Reading the syntax
///
/// Authentication.plain(...) is a Swift value supplying username and password, not an
/// IMAP command itself. The `PLAIN` SASL payload has three NUL-separated fields; NUL is
/// byte zero, not the printed letters N-U-L. Base64 makes these bytes printable but does
/// not encrypt them. TLS supplies confidentiality for this example's fictional secret.
///
/// In * `CAPABILITY`, `IMAP4rev1` names the base protocol, `AUTH=PLAIN` advertises the mechanism,
/// and `SASL-IR` permits sending the initial response on `AUTHENTICATE`'s command line.
/// = separates an advertised feature from its parameter, not a password assignment.
/// Authentication logs into the account; it does not open a mailbox (the folder-like
/// message container) or select a message by sequence number/`UID`.
///
/// Wire notation: `C:` marks client output and `S:` marks server output; these labels
/// are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
/// echoed in completion replies, not account IDs or message numbers. A tagged `OK`
/// confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
/// command or arguments. Text after the status explains it in the server's own words.
/// A leading `*` is an untagged data/update marker, not success or a wildcard there.
///
/// ### Results and implementation notes
///
/// Illustrative inputs and current mappings; identifiers and server text may vary.
///
/// Value: Authentication.plain(`"demo"`, password: `"secret"`) (fictional credentials).
/// Mechanism: `PLAIN`. User: demo. Raw initial bytes: NUL + demo + NUL + secret.
/// Wire base64 for those bytes: AGRlbW8Ac2VjcmV0. Description omits the password.
///
/// These tokens advertise availability; they do not contain a password or prove login.
/// A later tagged `OK` or `NO` determines whether the authentication attempt succeeded.
///
/// Authentication.xoauth2(`"demo"`, token: `"fictional-token"`) selects `XOAUTH2` as a model
/// value, but IMAPClient rejects this unimplemented path. Directly accessing its
/// initialResponse currently terminates through fatalError rather than returning bytes.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
