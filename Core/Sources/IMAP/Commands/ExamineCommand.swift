// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import NIOIMAP

/// - Warning: This struct is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside an async throwing IMAPClient instance method in IMAPClient.swift,
/// // after connecting and authenticating.
/// // Open INBOX read-only; later FETCH operations use this mailbox.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 EXAMINE "INBOX"
/// // S: * 8 EXISTS
/// // S: * OK [UIDVALIDITY 777] UIDs valid
/// // S: A001 OK [READ-ONLY] EXAMINE completed
///
/// let command = ExamineCommand(MailboxName("INBOX"))
///
/// // Send the command and wait for completion; failures throw.
/// let status = try await execute(command: command)
/// print(status.messageCount as Any)
/// print(status.uidValidity as Any)
/// // For these replies, messageCount is 8 and uidValidity is 777.
/// // The shared collector does not expose the READ-ONLY response code.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `let status = try await client.examine(mailbox: MailboxName("INBOX"))`.
///
/// ## Purpose
///
/// Selects a mailbox for read-only access and collects its initial status.
///
/// ## Overview
///
/// Use this to inspect messages and initial mailbox state while requesting read-only
/// access. Subsequent message operations refer to this selected mailbox, but the server
/// must not allow this selection to make persistent mailbox changes.
///
/// ## Protocol context
///
/// RFC 3501 defines `EXAMINE` as the read-only counterpart of `SELECT`. The responses have
/// the same general shape, so ExamineHandler aliases SelectHandler. The result contains
/// the counters and `UID` fields the shared collector recognizes, not a complete record
/// of every selection response or the server's access-mode indication.
///
/// See [RFC 3501, section 6.3.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.2).

struct ExamineCommand: IMAPCommand {
    /// The mailbox name sent as a command argument.

    let mailboxName: MailboxName

    /// Creates the `EXAMINE` command.
    ///
    /// - Parameter mailboxName: The mailbox name sent to the server.

    init(_ mailboxName: MailboxName) {
        self.mailboxName = mailboxName
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = MailboxStatus

    /// The response handler that produces this command's result.

    typealias Handler = ExamineHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "examine \"\(mailboxName)\"" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .examine(mailboxName))
    }
}

/// - Warning: This type alias is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///

typealias ExamineHandler = SelectHandler

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-ExamineCommand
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
/// C: A001 EXAMINE "INBOX"
/// S: * FLAGS (\Seen \Answered \Flagged \Deleted \Draft)
/// S: * 8 EXISTS
/// S: * 0 RECENT
/// S: * OK [UIDVALIDITY 777] UIDs valid
/// S: * OK [UIDNEXT 103] Next UID
/// S: A001 OK [READ-ONLY] EXAMINE completed
/// ```
///
///
/// ### Reading the syntax
///
/// `EXAMINE "INBOX"` makes INBOX the working mailbox in read-only mode. Mailbox means
/// a server message container usually shown as a folder. INBOX is the incoming mailbox;
/// quotes delimit its name. Later `FETCH` requests can read this selection's messages.
///
/// `FLAGS` (...) lists state markers: `\Seen` read, `\Answered` replied, `\Flagged` starred,
/// `\Deleted` marked for removal, and `\Draft` unfinished. EXISTS is the total message
/// count; `RECENT` counts protocol-recent arrivals, not unread messages. `UIDVALIDITY` is
/// the mailbox's UID-generation marker, and `UIDNEXT` predicts the next assigned identifier.
/// `[READ-ONLY]` confirms the access mode rather than describing a message flag. The
/// bracketed codes are structured data; the words following them are explanatory text.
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
/// Plain English: Open INBOX as the working mailbox in read-only mode for later message
/// inspection.
///
/// Result: MailboxStatus with messageCount `8`, recentCount `0`, uidValidity `777`, nextUID `103`.
/// The shared collector ignores the `FLAGS` list and `READ-ONLY` code. They are protocol
/// context rather than additional fields returned by this implementation.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
