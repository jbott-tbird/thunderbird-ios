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
/// // Copy UIDs 101 through 102 from INBOX into Archive.
/// try await select(mailbox: MailboxName("INBOX"))
/// // Archive must already exist.
/// let identifiers = MessageIdentifierRange<UID>(101...102)
/// let messages = UIDSet(range: identifiers)
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 UID COPY 101:102 "Archive"
/// // S: A001 OK COPY completed
///
/// let command = UIDCopyCommand(messages, to: MailboxName("Archive"))
///
/// // Send the command and wait for completion; failures throw.
/// try await execute(command: command)
/// // COPY keeps the originals in INBOX; the wrapper returns Void.
/// // A server COPYUID response is not exposed as a destination-UID mapping.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. There is
/// currently no public `IMAPClient.copy` method.
///
/// ## Purpose
///
/// Copies messages identified by `UID` to another mailbox.
///
/// ## Overview
///
/// Use this to copy messages addressed by cached mailbox UIDs, leaving the source
/// messages in place. A destination copy receives an identifier in the destination's
/// `UID` namespace; the source `UID` is not its new identifier.
///
/// ## Protocol context
///
/// RFC 3501 defines `UID COPY` by applying `COPY` to UIDs instead of sequence numbers.
/// The wrapper returns Void and reuses VoidResultHandler, so callers do not receive
/// any `UIDPLUS` `COPYUID` mapping carried by the server's completion text.
///
/// See [RFC 3501, section 6.4.7](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.7).
/// `UID` commands use mailbox-scoped identifiers; see [RFC 3501, section
/// 6.4.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.8).
/// `COPYUID` mappings are defined by [RFC 4315](https://www.rfc-editor.org/rfc/rfc4315.html).

struct UIDCopyCommand: IMAPCommand {
    /// The nonempty message identifier set in the selected mailbox.

    let identifiers: UIDSetNonEmpty

    /// The mailbox name sent as a command argument.

    let mailboxName: MailboxName

    /// Creates the `UID COPY` command.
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

    var name: String { "copy" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .uidCopy(.set(identifiers), mailboxName))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-UIDCopyCommand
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
/// C: A001 UID COPY 101:102 "Archive"
/// S: A001 OK [COPYUID 777 101:102 501:502] UID COPY completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A001 UID COPY 101:102 "Archive"
/// S: A001 NO Permission denied
/// ```
///
///
/// ### Reading the syntax
///
/// A mailbox is the server container that mail apps usually display as a folder.
/// Assume a source mailbox was selected earlier; its name is not repeated in `UID COPY`.
/// `UID` tells `COPY` to interpret `101:102` as existing UIDs from `101` through `102` inclusive,
/// not the 101st and 102nd positions. A `UID` belongs to one mailbox/`UIDVALIDITY` identity;
/// it is not the Message-ID from a message header. Gaps in `UID` ranges are possible.
/// `"Archive"` is one quoted destination mailbox name. `COPY` preserves source messages.
///
/// `COPYUID` has three arguments: `777` is the destination's `UIDVALIDITY` marker;
/// `101:102` lists the source UIDs; `501:502` lists corresponding newly assigned destination
/// UIDs. Here `101` maps to `501` and `102` to `502`. The wrapper does not expose this mapping.
/// Permission denied means the server refused the requested copy.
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
/// Plain English: Copy existing UIDs `101` through `102` from the selected mailbox into Archive,
/// keeping the originals.
///
/// Result: Void. The `COPYUID` code identifies destination `UIDVALIDITY` `777` and the
/// source-to-destination `UID` mapping; the current handler does not expose that mapping.
/// Source messages remain present, and destination UIDs `501:502` belong to Archive.
///
/// Result: handler failure rather than a partial-copy report.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
