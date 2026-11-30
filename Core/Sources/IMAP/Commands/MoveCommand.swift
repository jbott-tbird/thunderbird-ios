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
/// // Move position 2 from INBOX into Archive.
/// try await select(mailbox: MailboxName("INBOX"))
/// // The server must advertise MOVE; Archive must already exist.
/// try isSupported(Capability(rawValue: "MOVE")!)
/// let messages = SequenceSet(SequenceNumber(rawValue: 2))
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 MOVE 2 "Archive"
/// // S: * 2 EXPUNGE
/// // S: A001 OK MOVE completed
///
/// let command = MoveCommand(messages, to: MailboxName("Archive"))
///
/// // Send the command and wait for completion; failures throw.
/// try await execute(command: command)
/// // MOVE removes source messages; the wrapper returns Void on accepted completion.
/// // The current void handler can reject the EXPUNGE update above, causing a throw
/// // even if the server moved the message; reconcile before retrying.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. There is
/// currently no public `IMAPClient.move` method.
///
/// ## Purpose
///
/// Moves messages identified by sequence number into another mailbox.
///
/// ## Overview
///
/// Use this to transfer messages out of the selected mailbox into another mailbox
/// without issuing a separate `COPY`, flag update, and `EXPUNGE` sequence. Identifiers are
/// current sequence numbers and require the server's `MOVE` extension.
///
/// ## Protocol context
///
/// RFC 6851 adds `MOVE` to copy messages and remove their source instances without
/// expunging unrelated deleted messages. This wrapper reports only success or failure.
/// The server can also send expunge notifications; the shared void handler does not
/// aggregate those notifications or expose destination `UID` mappings.
///
/// Requires the `MOVE` extension; see [RFC 6851, section
/// 3](https://www.rfc-editor.org/rfc/rfc6851.html#section-3).

struct MoveCommand: IMAPCommand {
    /// The nonempty message identifier set in the selected mailbox.

    let identifiers: MessageIdentifierSetNonEmpty<SequenceNumber>

    /// The mailbox name sent as a command argument.

    let mailboxName: MailboxName

    /// Creates the `MOVE` command.
    ///
    /// - Parameters:
    ///   - identifiers: A nonempty set of message identifiers in the selected mailbox.
    ///   - mailboxName: The mailbox name sent to the server.

    init(_ identifiers: MessageIdentifierSetNonEmpty<SequenceNumber>, to mailboxName: MailboxName) {
        self.identifiers = identifiers
        self.mailboxName = mailboxName
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = Void

    /// The response handler that produces this command's result.

    typealias Handler = VoidResultHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "move" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .move(.set(identifiers), mailboxName))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-MoveCommand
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
/// C: A001 MOVE 2 "Archive"
/// S: * 2 EXPUNGE
/// S: A001 OK MOVE completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A001 MOVE 2 "Archive"
/// S: A001 BAD Unknown command
/// ```
///
///
/// ### Reading the syntax
///
/// Assume a source mailbox (the folder currently open for message operations) was
/// selected earlier. `MOVE` `2` `"Archive"` transfers its current second message into the
/// mailbox named Archive. The quotes delimit the destination name, not a special folder
/// type. Unlike `COPY`, `MOVE` removes the source instance after transferring it.
/// `2` is a sequence position, not a `UID`; later positions shift when it is removed.
///
/// The untagged * `2` `EXPUNGE` means position `2` was removed from the selected mailbox.
/// It is a notification, not another command to perform the deletion. A final tagged
/// `OK` confirms completion; `BAD` Unknown command means `MOVE` was not accepted as supported.
/// The notes below explain why this implementation can reject the valid notification.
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
/// Plain English: Transfer the selected mailbox's second message into Archive and remove its
/// source instance.
///
/// Protocol meaning: the source instance was removed and the message was transferred.
/// Current handler limitation: the untagged `EXPUNGE` is unexpected to VoidResultHandler,
/// so the operation can be reported as failed even though the server moved the message.
/// Do not infer that the server made no changes from that failure alone.
///
/// Possible response without `MOVE` support; no automatic `COPY`/`STORE` fallback is provided.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
