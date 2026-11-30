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
/// // Rename the existing Projects folder using the server's / delimiter.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 RENAME "Projects" "Work/Projects"
/// // S: A001 OK RENAME completed
///
/// let command = RenameCommand(MailboxName("Projects"), to: MailboxName("Work/Projects"))
///
/// // Send the command and wait for completion; failures throw.
/// try await execute(command: command)
/// // The mailbox now has the new name; no mailbox object is returned.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `try await client.rename(mailbox: MailboxName("Projects"), to: MailboxName("Work/Projects"))`.
///
/// ## Purpose
///
/// Renames a mailbox on the server.
///
/// ## Overview
///
/// Use this to change a mailbox name or move it within the server's naming hierarchy.
/// The target is a complete server mailbox name, not a local display label. The server
/// controls which renames and hierarchy changes are allowed.
///
/// ## Protocol context
///
/// RFC 3501 describes `RENAME`, including special INBOX behavior and effects on subordinate
/// names. This wrapper sends no extension parameters and returns Void; it does not
/// refresh cached mailbox paths or subscriptions after the operation.
///
/// See [RFC 3501, section 6.3.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.5).

struct RenameCommand: IMAPCommand {
    /// The mailbox name sent as a command argument.

    let mailboxName: MailboxName

    /// The new mailbox name requested by `RENAME`.

    let targetName: MailboxName

    /// Creates the `RENAME` command.
    ///
    /// - Parameters:
    ///   - mailboxName: The mailbox name sent to the server.
    ///   - targetName: The destination name for the mailbox.

    init(_ mailboxName: MailboxName, to targetName: MailboxName) {
        self.mailboxName = mailboxName
        self.targetName = targetName
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = Void

    /// The response handler that produces this command's result.

    typealias Handler = VoidResultHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "rename \"\(mailboxName)\" to \"\(targetName)\"" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .rename(from: mailboxName, to: targetName, parameters: [:]))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-RenameCommand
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
/// C: A001 RENAME "Projects" "Work/Projects"
/// S: A001 OK RENAME completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A001 RENAME "Projects" "Work/Projects"
/// S: A001 NO Destination already exists
/// ```
///
///
/// ### Reading the syntax
///
/// `RENAME` has an old mailbox name and a new mailbox name. Mailbox is the protocol term
/// for a server message container that the UI usually calls a folder. `"Projects"` is the
/// old name; `"Work/Projects"` is the desired new name. Quotes delimit each name.
/// If this server's hierarchy delimiter is /, Work/Projects means Projects under Work;
/// a slash is not universally the separator, and should not be guessed from this example.
///
/// This changes a mailbox name/path, not a message subject or the selected mailbox by
/// position. `OK` confirms completion; `NO` Destination already exists means the server
/// refused because the new name conflicts. Neither response returns the updated folder tree.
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
/// Plain English: Rename Projects to Work/Projects; if / is the server delimiter, place it
/// under Work.
///
/// Result: Void. The wrapper does not return a replacement Mailbox or rewrite cached
/// paths; refresh server mailbox information after the rename.
///
/// Result: failure rather than an automatically merged destination mailbox.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
