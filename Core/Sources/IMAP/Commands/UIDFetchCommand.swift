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
/// // Read identifiers and flags using mailbox UID 101, not position 101.
/// try await select(mailbox: MailboxName("INBOX"))
/// let messages = UIDSet(UID(rawValue: 101))
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 UID FETCH 101 (UID FLAGS)
/// // S: * 2 FETCH (UID 101 FLAGS (\Seen))
/// // S: A001 OK FETCH completed
///
/// let command = UIDFetchCommand(messages, attributes: [.uid, .flags])
///
/// // Send the command and wait for completion; failures throw.
/// let fetched = try await execute(command: command)
/// for (position, message) in fetched {
///     print(position, message.uid as Any)
/// }
/// // Results are keyed by sequence number, including for UID requests.
/// // These attributes do not request a message body.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site in the IMAP module: `let fetched = try await client.fetch(uid: messages, attributes: [.uid,
/// .flags])`.
///
/// ## Purpose
///
/// Fetches messages by `UID`, returning results keyed by sequence number.
///
/// ## Overview
///
/// Use this to refresh messages identified by cached UIDs rather than their current
/// positions. UIDs remain meaningful only for the same mailbox and `UIDVALIDITY` value.
/// The shared FetchHandler still keys results by response sequence number; inspect each
/// Message.uid to associate the result with the requested `UID`.
///
/// ## Protocol context
///
/// RFC 3501's `UID` command changes how the request identifies messages, while `FETCH`
/// responses retain sequence-number prefixes. Missing UIDs may produce no response;
/// an empty result can therefore be a successful command rather than an error.
///
/// See [RFC 3501, section 6.4.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.5).
/// `UID` commands use mailbox-scoped identifiers; see [RFC 3501, section
/// 6.4.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.8).

struct UIDFetchCommand: IMAPCommand {
    /// The nonempty message identifier set in the selected mailbox.

    let identifiers: UIDSetNonEmpty

    /// The message or mailbox attributes requested by the command.

    let attributes: [FetchAttribute]

    /// Creates the `UID FETCH` command.
    ///
    /// - Parameters:
    ///   - identifiers: A nonempty set of message identifiers in the selected mailbox.
    ///   - attributes: The attributes to request for each message or mailbox.

    init(_ identifiers: UIDSetNonEmpty, attributes: [FetchAttribute]) {
        self.identifiers = identifiers
        self.attributes = attributes
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = [SequenceNumber: Message]

    /// The response handler that produces this command's result.

    typealias Handler = FetchHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "fetch" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .uidFetch(.set(identifiers), attributes, []))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-UIDFetchCommand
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
/// C: A001 UID FETCH 101:102 (UID FLAGS)
/// S: * 2 FETCH (UID 101 FLAGS (\Seen))
/// S: * 5 FETCH (UID 102 FLAGS ())
/// S: A001 OK UID FETCH completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A002 UID FETCH 999 (UID FLAGS)
/// S: A002 OK UID FETCH completed
/// ```
///
///
/// ### Reading the syntax
///
/// Assume a source mailbox (folder-like message container) was selected earlier.
/// `UID FETCH` reads data for mailbox identifiers, not current message positions.
/// `101:102` is an inclusive `UID` range containing UIDs `101` and `102` if they exist;
/// `UID` ranges can have gaps. `999` in the second example requests just `UID` `999`.
/// (`UID` `FLAGS`) asks for the `UID` and state markers, not message text or attachments.
///
/// In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `2` is current position and `101` is `UID`.
/// The second response's position `5` likewise does not mean `UID` `5`. `\Seen` means read;
/// `FLAGS` () explicitly means no flags. Positions shift after expunges; UIDs remain
/// stable for the same mailbox and `UIDVALIDITY`. `OK` with no `FETCH` data means none of
/// the requested UIDs produced a message, rather than a fabricated empty message.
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
/// Plain English: Read `UID` and flags for existing UIDs `101` through `102` in the selected
/// mailbox.
///
/// Result keys: `2` and `5`. Their Message.uid values are `101` and `102` respectively.
/// The second message has an empty flag set, which differs from no returned message.
///
/// Plain English: Look up `UID` `999` and request its identifier/flags; no data is returned if it
/// does not exist.
/// Result: an empty dictionary when `UID` `999` no longer exists.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
