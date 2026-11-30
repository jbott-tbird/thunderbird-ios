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
/// // Delete the existing Old Projects mailbox and its contents.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 DELETE "Old Projects"
/// // S: A001 OK DELETE completed
///
/// let command = DeleteCommand(MailboxName("Old Projects"))
///
/// // Send the command and wait for completion; failures throw.
/// try await execute(command: command)
/// // The mailbox is removed; this operation returns Void.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `try await client.delete(mailbox: MailboxName("Old Projects"))`.
///
/// ## Purpose
///
/// Deletes a mailbox; this does not remove its name from the subscription list.
///
/// ## Overview
///
/// Use this when removing a mailbox from the account. This changes server mailbox
/// state rather than setting Deleted flags on individual messages; the server can
/// refuse deletion for protected or otherwise unsuitable mailboxes.
///
/// ## Protocol context
///
/// RFC 3501 defines `DELETE` independently of subscriptions and message expunging.
/// A mailbox's subscription entry may remain after deletion. The wrapper returns Void
/// on success and does not return a list of removed messages or hierarchy changes.
///
/// See [RFC 3501, section 6.3.4](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.4).

struct DeleteCommand: IMAPCommand {
    /// The mailbox name sent as a command argument.

    let mailboxName: MailboxName

    /// Creates the `DELETE` command.
    ///
    /// - Parameter mailboxName: The mailbox name sent to the server.

    init(_ mailboxName: MailboxName) {
        self.mailboxName = mailboxName
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = Void

    /// The response handler that produces this command's result.

    typealias Handler = VoidResultHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "delete \"\(mailboxName)\"" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .delete(mailboxName))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-DeleteCommand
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
/// C: A001 DELETE "Old Projects"
/// S: A001 OK DELETE completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A001 DELETE "Old Projects"
/// S: A001 NO Mailbox cannot be deleted
/// ```
///
///
/// ### Reading the syntax
///
/// `DELETE "Old Projects"` asks to remove the mailbox named Old Projects. Mailboxes are
/// server-side message containers typically displayed as folders, not email accounts.
/// The quotes make the two words one name; the space is part of the name, quotes are not.
/// The target is explicit, rather than inferred from the currently selected mailbox.
///
/// `OK` means the server completed deletion. This operation concerns the mailbox itself,
/// not merely a `\Deleted` flag on one message. Subscription entries may remain. `NO` says
/// the server refused deletion; the following words describe its reason. These examples
/// are separate possible outcomes, not two responses to one completed command.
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
/// Plain English: Delete the mailbox/folder whose single name is Old Projects, including its
/// space.
///
/// Result: Void. Refresh `LIST` to obtain the current mailbox hierarchy.
/// A separate subscription entry may still exist; `DELETE` is not `UNSUBSCRIBE`.
///
/// Result: failure. This is unrelated to marking individual messages Deleted.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
