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
/// // after connecting, before authenticating; LOGIN must be permitted.
/// // Log in with fictional credentials over the existing TLS connection.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 LOGIN "demo" "fictional-password"
/// // S: A001 OK [CAPABILITY IMAP4rev1 IDLE] Logged in
///
/// let command = LoginCommand(username: "demo", password: "fictional-password")
///
/// // Send the command and wait for completion; failures throw.
/// let advertised = try await execute(command: command)
/// capabilities.formUnion(advertised)
/// // Successful completion authenticates the session and adds advertised features.
/// // No mailbox is selected by LOGIN.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `try await client.login(username: "demo", password: "fictional-password")`.
///
/// ## Purpose
///
/// Authenticates with the IMAP `LOGIN` command using a username and password.
///
/// ## Overview
///
/// Use this for username/password login, including the client's fallback when the
/// `PLAIN` `SASL-IR` path cannot complete. It sends both credentials as IMAP arguments;
/// the transport supplies their confidentiality. The readable command name omits the password.
///
/// ## Protocol context
///
/// RFC 3501 defines `LOGIN` as entering the authenticated state after a successful tagged
/// reply. This wrapper returns capabilities collected by CapabilityHandler, which may
/// be empty. Capabilities embedded only in an `OK` response code are not collected here;
/// NIOIMAP may still use those codes internally to update its wire encoding options.
///
/// See [RFC 3501, section 6.2.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.2.3).

struct LoginCommand: IMAPCommand {
    /// The account login name sent by `LOGIN`.

    let username: String

    /// The account password sent by `LOGIN` over the protected connection.

    let password: String

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = [Capability]

    /// The response handler that produces this command's result.

    typealias Handler = CapabilityHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "login \"\(username)\"" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .login(username: username, password: password))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-LoginCommand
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
/// C: A001 LOGIN "demo" "fictional-password"
/// S: A001 OK [CAPABILITY IMAP4rev1 IDLE] Logged in
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A001 LOGIN "demo" "fictional-password"
/// S: A001 NO Invalid credentials
/// ```
///
///
/// ### Reading the syntax
///
/// `LOGIN` takes username then password. `"demo"` and `"fictional-password"` are quoted
/// string arguments; quotes delimit them and allow spaces without becoming part of the
/// credential. This is an example of authentication over TLS, not real account data.
///
/// `OK` means the login succeeded. [`CAPABILITY` `IMAP4rev1` `IDLE`] is a bracketed response
/// code advertising features, not a folder list or message data. `NO` Invalid credentials
/// means the login was refused. Login changes session authentication, not the working
/// mailbox; a mailbox (the folder-like message container) is selected later.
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
/// Plain English: Log in as demo using the fictional password; the two quoted strings are the
/// login arguments.
///
/// Protocol meaning: authentication succeeded and the `OK` code advertises capabilities.
/// Current handler result: an empty array, because it reads untagged capability lists
/// rather than the bracketed `CAPABILITY` code. Existing cached capabilities are retained.
///
/// Result: a failed command; no capability array is returned.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
