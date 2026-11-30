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
/// // Mark the message at position 2 as read in a writable mailbox.
/// try await select(mailbox: MailboxName("INBOX"))
/// let messages = SequenceSet(SequenceNumber(rawValue: 2))
/// let update = StoreData.flags(.add(silent: true, list: [.seen]))
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 STORE 2 +FLAGS.SILENT (\Seen)
/// // S: A001 OK STORE completed
///
/// let command = StoreCommand(messages, data: update)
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
/// Updates message flags or Gmail labels using sequence numbers.
///
/// ## Overview
///
/// Use this to add, remove, or replace flags on messages in the selected mailbox,
/// such as marking a message read or starred. StoreData can also represent Gmail label
/// updates when that extension is supported. Identifiers are current sequence numbers.
///
/// ## Protocol context
///
/// RFC 3501 defines `STORE` flag operations and the .SILENT form, which suppresses the
/// normal update responses. Gmail documents label operations separately. This wrapper
/// returns Void; its handler does not collect unsolicited `FETCH` flag updates and can
/// reject them as unexpected responses. It passes no conditional-store modifiers.
///
/// See [RFC 3501, section 6.4.6](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.6).
/// Gmail label operations are documented in the
/// [Gmail IMAP extension guide](https://developers.google.com/workspace/gmail/imap/imap-extensions).

struct StoreCommand: IMAPCommand {
    /// The nonempty message identifier set in the selected mailbox.

    let identifiers: MessageIdentifierSetNonEmpty<SequenceNumber>

    /// The flag or label update encoded by `STORE`.

    let data: StoreData

    /// Creates the `STORE` command.
    ///
    /// - Parameters:
    ///   - identifiers: A nonempty set of message identifiers in the selected mailbox.
    ///   - data: The flag or label replacement, addition, or removal operation.

    init(_ identifiers: MessageIdentifierSetNonEmpty<SequenceNumber>, data: StoreData) {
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
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .store(.set(identifiers), [], data))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-StoreCommand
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
/// C: A001 STORE 2 +FLAGS.SILENT (\Seen)
/// S: A001 OK STORE completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A002 STORE 2 +FLAGS (\Seen)
/// S: * 2 FETCH (FLAGS (\Seen))
/// S: A002 OK STORE completed
/// ```
///
///
/// ### Reading the syntax
///
/// Assume a mailbox (server folder-like container) was selected earlier. `STORE` changes
/// message metadata there, not body text. The argument `2` selects its current second
/// message by sequence number. Positions can shift; `UID STORE` is the identifier form.
///
/// `+FLAGS` adds the listed flags, `-FLAGS` removes them, and `FLAGS` without a sign replaces
/// the whole flag set. (`\Seen`) is a one-item flag list: Seen means read. Other common
/// system flags include `\Answered` (replied), `\Flagged` (starred/flagged), and `\Deleted`
/// (marked for later expunge). Parentheses group flags; the backslash marks system names.
/// .SILENT suppresses the usual `FETCH` flag confirmation for this change, not every
/// possible server notification. Without it, * `2` `FETCH` reports the resulting flags;
/// `OK` confirms command completion. The implementation caveat below still applies.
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
/// Plain English: Add the read flag to position `2`; suppress the usual `FETCH` confirmation of
/// this flag change.
///
/// Result: Void; the server adds Seen without the normal `FETCH` confirmation.
///
/// Plain English: Add the read flag to position `2` and allow a `FETCH` reply describing its
/// resulting flags.
/// The non-silent form can return updated flags. The shared void handler currently
/// rejects that `FETCH` response instead of returning or collecting the flag set.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
