// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import NIOCore
import NIOIMAP

/// - Warning: This struct is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside an async throwing IMAPClient instance method in IMAPClient.swift,
/// // after connecting, before authenticating; the server must support AUTH=PLAIN.
/// // Authenticate with fictional credentials over the existing TLS connection.
/// try isSupported(.saslIR)
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 AUTHENTICATE PLAIN AGRlbW8AZmljdGlvbmFsLXBhc3N3b3Jk
/// // S: A001 OK [CAPABILITY IMAP4rev1 IDLE] Authenticated
///
/// let command = AuthenticateCommand(.plain("demo", password: "fictional-password"))
///
/// // Send the command and wait for completion; failures throw.
/// let advertised = try await execute(command: command)
/// capabilities.formUnion(advertised)
/// // The initial response is base64 of NUL + demo + NUL + fictional-password.
/// // This logs in and merges returned capabilities; it does not select a mailbox.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `try await client.authenticate(.plain("demo", password: "fictional-password"))`. The public
/// method handles the capability check and LOGIN fallback.
///
/// ## Purpose
///
/// Authenticates using a SASL mechanism and an optional initial response.
///
/// ## Overview
///
/// Use this to start a SASL login when a server supports the chosen mechanism and,
/// for an initial response, `SASL-IR`. Authentication chooses the mechanism and supplies
/// the initial bytes; NIOIMAP performs wire encoding. The client currently uses this
/// path for `PLAIN` and falls back to `LOGIN` if the attempt fails.
///
/// ## Protocol context
///
/// RFC 3501 defines the SASL authentication exchange; RFC 4959 permits the first response
/// on the command line, avoiding a continuation round trip. The reused CapabilityHandler
/// collects untagged capability lists, but does not implement a challenge/response exchange.
/// `XOAUTH2` response encoding is not implemented.
///
/// See [RFC 3501, section 6.2.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.2.2).
/// Initial responses use [RFC 4959](https://www.rfc-editor.org/rfc/rfc4959.html).

struct AuthenticateCommand: IMAPCommand {
    /// The credentials and mechanism used for authentication.

    let authentication: Authentication

    /// Creates the `AUTHENTICATE` command.
    ///
    /// - Parameter authentication: Credentials and the SASL mechanism to encode.

    init(_ authentication: Authentication) {
        self.authentication = authentication
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = [Capability]

    /// The response handler that produces this command's result.

    typealias Handler = CapabilityHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "authenticate \"\(authentication.user)\"" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(
            tag: tag,
            command:
                .authenticate(
                    mechanism: authentication.mechanism,
                    initialResponse: try? authentication.initialResponse
                )
        )
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-AuthenticateCommand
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
/// C: A001 AUTHENTICATE PLAIN AGRlbW8Ac2VjcmV0
/// S: * CAPABILITY IMAP4rev1 IDLE
/// S: A001 OK Authenticated
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A001 AUTHENTICATE PLAIN AGRlbW8Ac2VjcmV0
/// S: A001 NO Authentication failed
/// ```
///
///
/// ### Reading the syntax
///
/// `AUTHENTICATE` starts a SASL login. `PLAIN` is the mechanism argument; the final base64
/// word is its initial response, carrying empty authorization identity, username demo,
/// and password secret separated by NUL bytes before encoding. Base64 is transport
/// encoding, not encryption; this example assumes TLS and `SASL-IR` support.
///
/// No mailbox (folder-like container) is selected by logging in. The untagged `CAPABILITY`
/// list advertises features available in the session: `IMAP4rev1` is the base protocol and
/// `IDLE` supports change notifications. A tagged `OK` says authentication succeeded; `NO`
/// says the login attempt failed. The server text is an explanation, not another credential.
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
/// Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
/// Each exchange is independent; server wording and generated identifiers vary.
///
/// Plain English: Log in with the `PLAIN` mechanism; the last argument encodes the fictional
/// credentials described above.
///
/// The base64 payload represents NUL + demo + NUL + secret (fictional credentials).
/// Result: capabilities `IMAP4rev1` and `IDLE` from the untagged list.
/// With only a tagged `OK`, the collected array is empty. An `OK` [`CAPABILITY` ...]
/// response code is not extracted by the current CapabilityHandler.
///
/// Result: handler failure; IMAPClient.authenticate attempts `LOGIN` as its fallback.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
