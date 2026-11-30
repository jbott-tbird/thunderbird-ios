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
/// and exposes the login name while keeping secrets out of its description. The client supports
/// `PLAIN` with a `LOGIN` fallback, plus `OAUTHBEARER` and `XOAUTH2` when advertised.
///
/// ## Protocol context
///
/// RFC 4616 defines `PLAIN` as authorization identity, authentication identity, and password
/// separated by NUL bytes. It supplies no encryption; TLS protects the credential exchange.
/// RFC 4959 lets the initial response travel on `AUTHENTICATE` itself. Gmail defines `XOAUTH2`
/// separately from the `OAUTHBEARER` mechanism defined in RFC 7628.
/// See [RFC 4959](https://www.rfc-editor.org/rfc/rfc4959.html) for initial-response negotiation.
///
/// `PLAIN` payloads follow [RFC 4616, section
/// 2](https://www.rfc-editor.org/rfc/rfc4616.html#section-2).

public enum Authentication: CustomStringConvertible, Equatable, Sendable {
    /// The NIOIMAP SASL mechanism identifier.

    public typealias Mechanism = AuthenticationMechanism

    /// Username and OAuth access token credentials for `OAUTHBEARER`.

    case oauthbearer(_ user: String, token: String)

    /// Username and password credentials for `PLAIN` or `LOGIN`.

    case plain(_ user: String, password: String)

    /// Username and OAuth access token credentials for `XOAUTH2`.

    case xoauth2(_ user: String, token: String)

    /// The SASL mechanism associated with these credentials.

    public var mechanism: Mechanism {
        switch self {
        case .oauthbearer: .oauthBearer
        case .plain: .plain
        case .xoauth2: .xoauth2
        }
    }

    /// The account login name without its password or token.

    public var user: String {
        switch self {
        case .oauthbearer(let user, _), .plain(let user, _), .xoauth2(let user, _): user
        }
    }

    /// - Warning: This property is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// The raw initial SASL response for the selected mechanism. NIOIMAP encodes it for the wire.
    /// `PLAIN` sends an empty authorization identity, the username, and the password separated by NUL bytes.
    /// See [RFC 4616, section 2](https://www.rfc-editor.org/rfc/rfc4616.html#section-2).

    var initialResponse: InitialResponse {
        get throws {
            var data: Data = Data()
            switch self {
            case .oauthbearer(let user, let token):
                // The user goes in the GS2 header, where "," and "=" have meaning; see `saslName`
                data = Data("n,a=\(user.saslName),".utf8) + Data([1]) + Data("auth=Bearer \(token)".utf8) + Data([1]) + Data([1])
            case .plain(let user, let password):
                data = Data([0]) + Data(user.utf8) + Data([0]) + Data(password.utf8)
            case .xoauth2(let user, let token):
                data = Data("user=\(user)".utf8) + Data([1]) + Data("auth=Bearer \(token)".utf8) + Data([1]) + Data([1])
            }
            return InitialResponse(ByteBuffer(bytes: data))
        }
    }

    /// - Warning: This property is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// The client response that answers a server challenge, so that the server can finish the exchange.
    ///
    /// None of these mechanisms has a real challenge step: the whole credential travels in ``initialResponse``, and
    /// a server that accepts it replies with a tagged `OK` straight away. A challenge therefore only ever means
    /// "that credential was rejected, and here is why" (see ``AuthenticationFailure``). The server then waits,
    /// because in SASL every challenge must be answered before the exchange can end. Until the client sends this
    /// response the tagged `NO` never arrives, and the command sits there until it times out.
    ///
    /// What to send is fixed by each mechanism:
    ///
    /// - `OAUTHBEARER`: a single `0x01` byte, `AQ==` once base64-encoded.
    ///   [RFC 7628, section 3.2.3](https://www.rfc-editor.org/rfc/rfc7628#section-3.2.3): "The client MUST then
    ///   send either an additional client response consisting of a single %x01 (control A) character to the server
    ///   in order to allow the server to finish the exchange or a SASL abort message".
    /// - `XOAUTH2`: nothing, which goes out as an empty line. Google's
    ///   [XOAUTH2 protocol](https://developers.google.com/workspace/gmail/imap/xoauth2-protocol): "The client sends
    ///   an empty response ("\r\n") to the challenge containing the error message."
    /// - `PLAIN`: nothing. [RFC 4616](https://www.rfc-editor.org/rfc/rfc4616) defines no server challenge, so this
    ///   is never expected to be used. It exists so that a misbehaving server still gets an answer; an empty
    ///   response carries no credential, so the server can only reject it.
    ///
    /// - Note: The other way to end the exchange is to cancel it with a line holding a single `*`
    ///   ([RFC 3501, section 6.2.2](https://www.rfc-editor.org/rfc/rfc3501#section-6.2.2)). That isn't used here
    ///   because NIOIMAP base64-encodes every continuation response, so a literal `*` can't be sent through it.

    var challengeResponse: ByteBuffer {
        switch self {
        case .oauthbearer: ByteBuffer(bytes: [1])
        case .plain, .xoauth2: ByteBuffer()
        }
    }

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String {
        "\(mechanism) \"\(user)\""
    }
}

/// - Warning: This extension is not public. It groups IMAP implementation helpers whose default access is limited to this Swift source file.
///
/// ## Swift usage
///
/// ```swift
/// let escaped = "user=tag@example.com".saslName
/// ```
///
/// Inside Authentication.swift, use the escaped value in the GS2 header.
///
/// ## Purpose
///
/// Extends `String` with the encoding ``Authentication`` applies to a user name before sending it to a

private extension String {
    /// The string as a `saslname`: the form a user name must take inside the GS2 header of an `OAUTHBEARER` response.
    ///
    /// `OAUTHBEARER` starts its response with a GS2 header, `n,a=<user>,`
    /// ([RFC 7628, section 3.1](https://www.rfc-editor.org/rfc/rfc7628#section-3.1)). The header is a comma-separated
    /// list and `=` introduces an escape, so neither character can appear in the user name as itself.
    /// [RFC 5801, section 4](https://www.rfc-editor.org/rfc/rfc5801#section-4) defines what can:
    ///
    /// ```
    /// UTF8-1-safe    = %x01-2B / %x2D-3C / %x3E-7F
    ///                  ;; As UTF8-1 in RFC 3629 except
    ///                  ;; NUL, "=", and ",".
    /// saslname       = 1*(UTF8-char-safe / "=2C" / "=3D")
    /// gs2-authzid    = "a=" saslname
    /// ```
    ///
    /// So `,` is sent as `=2C` and `=` as `=3D`, after their hexadecimal character codes.
    /// [RFC 5802, section 5.1](https://www.rfc-editor.org/rfc/rfc5802#section-5.1), which uses the same rule, puts it
    /// plainly: "The characters ',' or '=' in usernames are sent as '=2C' and '=3D' respectively."
    ///
    /// This is not a formality. `=` is legal in the local part of an email address (`user=tag@example.com`), and a
    /// server that parses the header strictly rejects a user name that contains it unescaped, or reads a user name
    /// with an unescaped `,` as ending at the comma.
    ///
    /// Each character is replaced once, in a single pass. Two passes would have to run in the right order:
    /// replacing `,` first leaves an `=` behind for the second pass to escape again, turning `,` into `=3D2C`.
    ///
    /// - Note: Only `OAUTHBEARER` needs this. `XOAUTH2` and `PLAIN` separate their fields with control characters
    ///   and define no escaping.

    var saslName: String {
        reduce(into: "") { saslName, character in
            switch character {
            case ",": saslName += "=2C"
            case "=": saslName += "=3D"
            default: saslName.append(character)
            }
        }
    }
}

/// ## Swift usage
///
/// ```swift
/// let mechanism = AuthenticationMechanism.xoauth2
/// let label = mechanism.description
/// ```
///
/// Use the token to check whether the server advertises the OAuth mechanism.
///
/// ## Purpose
///
/// Provides OAuth mechanism tokens and a readable mechanism name.

extension AuthenticationMechanism: @retroactive CustomStringConvertible {
    /// OAuth 2.0 bearer tokens,  `OAUTHBEARER`, described in [RFC 7628](https://www.rfc-editor.org/info/rfc7628)

    public static let oauthBearer: Self = Self("OAUTHBEARER")!

    /// Google-proprietary [OAuth 2.0 mechanism ](https://developers.google.com/workspace/gmail/imap/xoauth2-protocol)

    public static let xoauth2: Self = Self("XOAUTH2")!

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
/// Authentication.xoauth2(`"demo"`, token: `"fictional-token"`) selects `XOAUTH2` and
/// encodes the login name and bearer token. Use `Authentication.oauthbearer` for a
/// server that advertises `AUTH=OAUTHBEARER`.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
