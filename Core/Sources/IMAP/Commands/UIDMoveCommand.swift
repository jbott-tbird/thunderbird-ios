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
/// // Move UID 101 from INBOX into Archive.
/// try await select(mailbox: MailboxName("INBOX"))
/// // The server must advertise MOVE; Archive must already exist.
/// try isSupported(Capability(rawValue: "MOVE")!)
/// let messages = UIDSet(UID(rawValue: 101))
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 UID MOVE 101 "Archive"
/// // S: * 2 EXPUNGE
/// // S: A001 OK MOVE completed
///
/// let command = UIDMoveCommand(messages, to: MailboxName("Archive"))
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
/// Moves messages identified by `UID` into another mailbox.
///
/// ## Overview
///
/// Use this to transfer messages addressed by mailbox UIDs rather than positions.
/// This is useful for cached selections whose sequence numbers may have changed since
/// they were displayed. The server must support the `MOVE` extension.
///
/// ## Protocol context
///
/// RFC 6851 defines `UID MOVE` with the same transfer semantics as `MOVE`. Its responses
/// can include expunge notifications and `UID` mappings, but this wrapper's result is
/// Void. The shared void handler does not collect those extra response payloads.
///
/// Requires the `MOVE` extension; see [RFC 6851, section
/// 3](https://www.rfc-editor.org/rfc/rfc6851.html#section-3).

struct UIDMoveCommand: IMAPCommand {
    /// The nonempty message identifier set in the selected mailbox.

    let identifiers: UIDSetNonEmpty

    /// The mailbox name sent as a command argument.

    let mailboxName: MailboxName

    /// Creates the `UID MOVE` command.
    ///
    /// - Parameters:
    ///   - identifiers: A nonempty set of message identifiers in the selected mailbox.
    ///   - mailboxName: The mailbox name sent to the server.

    init(_ identifiers: UIDSetNonEmpty, to mailboxName: MailboxName) {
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
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .uidMove(.set(identifiers), mailboxName))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-UIDMoveCommand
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
/// C: A001 UID MOVE 101 "Archive"
/// S: * 2 EXPUNGE
/// S: A001 OK UID MOVE completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A001 UID MOVE 101 "Archive"
/// S: A001 NO [TRYCREATE] Destination missing
/// ```
///
///
/// ### Reading the syntax
///
/// A mailbox is IMAP's folder-like message container. Assume the source is selected.
/// `UID MOVE 101` `"Archive"` transfers the message whose `UID` is `101` to the destination
/// named Archive and removes its source instance. `101` is not the 101st visible message.
/// The quoted name is one argument, and quotes are not stored as part of the name.
///
/// A `UID` is stable within a mailbox while `UIDVALIDITY` stays the same. A sequence number
/// is the message's current position and can shift. The response * `2` `EXPUNGE` reports
/// position `2` disappearing, even though the command addressed `UID` `101`. `OK` confirms
/// completion; `NO` `[TRYCREATE]` says the destination is missing and suggests creating it,
/// not that the server automatically creates it.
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
/// Plain English: Transfer `UID` `101` from the selected mailbox into Archive and remove its
/// source instance.
///
/// The request addresses `UID` `101`, but the `EXPUNGE` response identifies sequence number `2`.
/// The shared void handler currently rejects that untagged message-data response, so
/// this valid server exchange can produce a client-side failure after the move occurred.
/// Destination UIDs, if reported, are not returned by the wrapper.
///
/// Result: command failure; the destination is not created automatically.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
