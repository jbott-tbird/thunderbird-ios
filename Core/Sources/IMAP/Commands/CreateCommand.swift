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
/// // after connecting and authenticating.
/// // Create a new folder named Projects.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 CREATE "Projects"
/// // S: A001 OK CREATE completed
///
/// let command = CreateCommand(MailboxName("Projects"))
///
/// // Send the command and wait for completion; failures throw.
/// try await execute(command: command)
/// // Projects now exists; no mailbox object is returned.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `try await client.create(mailbox: MailboxName("Projects"))`.
///
/// ## Purpose
///
/// Creates a mailbox with optional extension parameters.
///
/// ## Overview
///
/// Use this when a user adds a folder or the account needs another server mailbox.
/// The name and hierarchy convention come from the server; creating a mailbox does
/// not select it or automatically add it to the subscription list.
///
/// ## Protocol context
///
/// RFC 3501 defines `CREATE` as a mailbox-management operation completed by a tagged
/// reply. Optional CreateParameter values let NIOIMAP encode extension parameters;
/// callers must choose parameters the server supports. This wrapper returns Void.
///
/// See [RFC 3501, section 6.3.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.3).

struct CreateCommand: IMAPCommand {
    /// The mailbox name sent as a command argument.

    let mailboxName: MailboxName

    /// The `CREATE` extension parameters to send to the server.

    let parameters: [CreateParameter]

    /// Creates the `CREATE` command.
    ///
    /// - Parameters:
    ///   - mailboxName: The mailbox name sent to the server.
    ///   - parameters: Extension parameters supported by the server; empty by default.

    init(_ mailboxName: MailboxName, parameters: [CreateParameter] = []) {
        self.mailboxName = mailboxName
        self.parameters = parameters
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = Void

    /// The response handler that produces this command's result.

    typealias Handler = VoidResultHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "create \"\(mailboxName)\"" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .create(mailboxName, parameters))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-CreateCommand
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
/// C: A001 CREATE "Projects"
/// S: A001 OK CREATE completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A001 CREATE "Projects"
/// S: A001 NO Mailbox already exists
/// ```
///
///
/// ### Reading the syntax
///
/// `CREATE "Projects"` asks the server to create a mailbox named Projects. A mailbox is
/// IMAP's message container, normally presented as a folder in an email app; it is not
/// a new email account. The quotes delimit one name and permit spaces when needed.
/// This command names its target explicitly and does not depend on a selected mailbox.
///
/// `OK` means the create operation completed. It does not select the mailbox or subscribe
/// to it. A hierarchy name such as `"Work/Projects"` uses / as a separator only if that
/// server advertises / as its hierarchy delimiter; another server may use a dot.
/// `NO` Mailbox already exists means creation was refused because that name already exists.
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
/// Plain English: Create the mailbox/folder named Projects; this does not open or subscribe to
/// it.
///
/// Result: Void. A later `LIST` obtains the new mailbox's attributes and delimiter;
/// `CREATE` itself returns neither a Mailbox value nor a subscription preference.
///
/// Result: command failure with no local mailbox object created by this wrapper.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
