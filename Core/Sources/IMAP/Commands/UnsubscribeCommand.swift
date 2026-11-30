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
/// // Remove Projects from the subscription list while keeping the mailbox.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 UNSUBSCRIBE "Projects"
/// // S: A001 OK UNSUBSCRIBE completed
///
/// let command = UnsubscribeCommand(MailboxName("Projects"))
///
/// // Send the command and wait for completion; failures throw.
/// try await execute(command: command)
/// // The subscription is removed; the folder and messages remain.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `try await client.unsubscribe(mailbox: MailboxName("Projects"))`.
///
/// ## Purpose
///
/// Removes a mailbox name from the server subscription list.
///
/// ## Overview
///
/// Use this when a user hides a folder from a subscription-based view. It removes
/// the server-side subscription preference without deleting the mailbox, removing its
/// messages, or changing the selected mailbox.
///
/// ## Protocol context
///
/// RFC 3501 treats `UNSUBSCRIBE` as removing a name from the subscription set. This
/// wrapper returns Void rather than an updated mailbox description; refresh the list
/// if the UI needs the latest subscription attributes.
///
/// See [RFC 3501, section 6.3.7](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.7).

struct UnsubscribeCommand: IMAPCommand {
    /// The mailbox name sent as a command argument.

    let mailboxName: MailboxName

    /// Creates the `UNSUBSCRIBE` command.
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

    var name: String { "unsubscribe \"\(mailboxName)\"" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .unsubscribe(mailboxName))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-UnsubscribeCommand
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
/// C: A001 UNSUBSCRIBE "Projects"
/// S: A001 OK UNSUBSCRIBE completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A001 UNSUBSCRIBE "Projects"
/// S: A001 NO Subscription update refused
/// ```
///
///
/// ### Reading the syntax
///
/// `UNSUBSCRIBE "Projects"` removes the name Projects from the server's subscription
/// list. Mailboxes are folder-like containers; unsubscribing can hide one from a client's
/// subscribed-folder view while leaving the mailbox and its messages on the server.
/// The quoted argument is a mailbox name, not a sender address or mailing-list subscription.
///
/// The command names its target explicitly rather than using the current selection.
/// `OK` confirms the subscription change; `NO` means it was refused. Neither outcome implies
/// that `DELETE` was sent or that any message was expunged.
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
/// Plain English: Remove Projects from the subscription list while keeping the mailbox and
/// messages.
///
/// Result: Void. Projects and its messages still exist; the subscription is removed.
/// Refresh a subscription-aware `LIST` to display updated subscription information.
///
/// Result: failure; this is not a mailbox-deletion operation.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
