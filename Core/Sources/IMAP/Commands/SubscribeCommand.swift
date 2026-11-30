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
/// // Add the existing Projects mailbox to the subscription list.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 SUBSCRIBE "Projects"
/// // S: A001 OK SUBSCRIBE completed
///
/// let command = SubscribeCommand(MailboxName("Projects"))
///
/// // Send the command and wait for completion; failures throw.
/// try await execute(command: command)
/// // The subscription is added; this does not select or create the mailbox.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `try await client.subscribe(mailbox: MailboxName("Projects"))`.
///
/// ## Purpose
///
/// Adds a mailbox name to the server subscription list.
///
/// ## Overview
///
/// Use this to mark a mailbox name as subscribed, for example when a user chooses
/// which folders should appear in a subscribed-folder view. Subscriptions are server
/// preferences; they do not select a mailbox or fetch its messages.
///
/// ## Protocol context
///
/// RFC 3501 defines `SUBSCRIBE` as adding a name to the subscription set, including names
/// that a server may permit even when the mailbox does not currently exist. The wrapper
/// returns Void; list mailboxes again to obtain updated subscription information.
///
/// See [RFC 3501, section 6.3.6](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.6).

struct SubscribeCommand: IMAPCommand {
    /// The mailbox name sent as a command argument.

    let mailboxName: MailboxName

    /// Creates the `SUBSCRIBE` command.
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

    var name: String { "subscribe \"\(mailboxName)\"" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .subscribe(mailboxName))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-SubscribeCommand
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
/// C: A001 SUBSCRIBE "Projects"
/// S: A001 OK SUBSCRIBE completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A001 SUBSCRIBE "Projects"
/// S: A001 NO Subscription not permitted
/// ```
///
///
/// ### Reading the syntax
///
/// `SUBSCRIBE "Projects"` adds the mailbox name Projects to the account's server-side
/// subscription list. A mailbox is the folder-like message container. Subscription is
/// a folder-visibility preference used by clients, not a paid subscription or new login.
/// Quotes delimit the single name and allow names with spaces; they are not part of it.
///
/// The target is named explicitly, so selecting a mailbox first is not what determines
/// the subscription target. `OK` means the subscription request completed; it does not
/// fetch messages or create/select the mailbox. `NO` says the preference change was refused.
/// `LIST` ... `RETURN` (`SUBSCRIBED`) can later report the subscription attribute.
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
/// Plain English: Add Projects to the server's folder subscription list without fetching its
/// messages.
///
/// Result: Void. A later `LIST` with `RETURN` (`SUBSCRIBED`) can report the subscription
/// attribute. No messages or mailbox status are returned by this operation.
///
/// Result: failure; the wrapper does not change local folder visibility itself.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
