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
/// // Mark UID 101 as read in a writable mailbox.
/// try await select(mailbox: MailboxName("INBOX"))
/// let messages = UIDSet(UID(rawValue: 101))
/// let update = StoreData.flags(.add(silent: true, list: [.seen]))
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 UID STORE 101 +FLAGS.SILENT (\Seen)
/// // S: A001 OK STORE completed
///
/// let command = UIDStoreCommand(messages, data: update)
///
/// // Send the command and wait for completion; failures throw.
/// try await execute(command: command)
/// // The Seen flag is added without replacing other flags.
/// // SILENT suppresses the requested flag echo; this wrapper returns Void.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. There is
/// currently no public `IMAPClient.store` method.
///
/// ## Purpose
///
/// Updates message flags or Gmail labels using UIDs.
///
/// ## Overview
///
/// Use this to update flags or supported Gmail labels for messages addressed by their
/// mailbox UIDs. This avoids relying on cached positions while another client may be
/// changing the selected mailbox.
///
/// ## Protocol context
///
/// RFC 3501 applies `STORE` operations to UIDs through `UID STORE`, while any `FETCH` updates
/// still identify messages by sequence number. This wrapper returns Void and sends no
/// conditional-store modifiers. Its shared handler can reject non-silent `FETCH` updates
/// rather than returning the changed flags.
///
/// See [RFC 3501, section 6.4.6](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.6).
/// `UID` commands use mailbox-scoped identifiers; see [RFC 3501, section
/// 6.4.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.8).
/// Gmail label operations are documented in the
/// [Gmail IMAP extension guide](https://developers.google.com/workspace/gmail/imap/imap-extensions).

struct UIDStoreCommand: IMAPCommand {
    /// The nonempty message identifier set in the selected mailbox.

    let identifiers: UIDSetNonEmpty

    /// The flag or label update encoded by `STORE`.

    let data: StoreData

    /// Creates the `UID STORE` command.
    ///
    /// - Parameters:
    ///   - identifiers: A nonempty set of message identifiers in the selected mailbox.
    ///   - data: The flag or label replacement, addition, or removal operation.

    init(_ identifiers: UIDSetNonEmpty, data: StoreData) {
        self.identifiers = identifiers
        self.data = data
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = Void

    /// The response handler that produces this command's result.

    typealias Handler = VoidResultHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "store" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .uidStore(.set(identifiers), [], data))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-UIDStoreCommand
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
/// C: A001 UID STORE 101 +FLAGS.SILENT (\Flagged)
/// S: A001 OK UID STORE completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A002 UID STORE 101 +FLAGS (\Flagged)
/// S: * 2 FETCH (UID 101 FLAGS (\Flagged))
/// S: A002 OK UID STORE completed
/// ```
///
///
/// ### Reading the syntax
///
/// Assume a mailbox (server folder-like container) was selected earlier. `UID STORE`
/// changes metadata of `UID` `101`, not the 101st message in the current order. UIDs are
/// stable within the same mailbox/`UIDVALIDITY`; sequence positions can shift.
///
/// `+FLAGS` adds flags; `-FLAGS` removes flags; plain `FLAGS` replaces them. .SILENT requests
/// no ordinary `FETCH` confirmation for this flag change. (`\Flagged`) is a list containing
/// the system flag used for starring/flagging a message. A backslash marks a system flag;
/// parentheses delimit the list. The variant without .SILENT returns a `FETCH` update.
/// In that update, `2` is current sequence position, `UID` `101` identifies the message, and
/// `FLAGS` (`\Flagged`) is the resulting state. `OK` completes the metadata change.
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
/// Plain English: Add the starred/flagged marker to `UID` `101`, suppressing the usual `FETCH`
/// confirmation.
///
/// Result: Void; the message with `UID` `101` gains the Flagged flag.
///
/// Plain English: Add the starred/flagged marker to `UID` `101` and allow a `FETCH` confirmation.
/// The `FETCH` prefix is sequence number `2`. This non-silent update is valid protocol
/// but is not collected by the current void handler and can cause a client failure.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
