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
/// // Open INBOX for message operations, requesting read/write access.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 SELECT "INBOX"
/// // S: * 8 EXISTS
/// // S: A001 OK [READ-WRITE] SELECT completed
///
/// let command = SelectCommand(MailboxName("INBOX"))
///
/// // Send the command and wait for completion; failures throw.
/// let status = try await execute(command: command)
/// print(status.messageCount as Any)
/// // For these replies, messageCount is 8; subsequent FETCH uses INBOX.
/// // The status collector does not expose the access-mode response code.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `let status = try await client.select(mailbox: MailboxName("INBOX"))`.
///
/// ## Purpose
///
/// Selects a mailbox for access that may be read/write or read-only, as allowed by the server.
///
/// ## Overview
///
/// Use this to establish the working mailbox before fetching or modifying messages.
/// Selection gives meaning to later sequence numbers and UIDs and obtains initial
/// mailbox state. The server may grant read-only access even though `SELECT` requests
/// read/write access.
///
/// ## Protocol context
///
/// RFC 3501 defines selection responses carrying counters, flags, `UID` state, and access
/// mode. This collector retains message/recent counts, `UIDNEXT`, `UIDVALIDITY`, and the
/// `UNSEEN` response value. It does not retain all response codes or access mode.
/// `UNSEEN` identifies the first unseen sequence number; its current storage in
/// MailboxStatus.unseenCount must not be interpreted as an actual unread count.
///
/// See [RFC 3501, section 6.3.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.1).

struct SelectCommand: IMAPCommand {
    /// The mailbox name sent as a command argument.

    let mailboxName: MailboxName

    /// Creates the `SELECT` command.
    ///
    /// - Parameter mailboxName: The mailbox name sent to the server.

    init(_ mailboxName: MailboxName) {
        self.mailboxName = mailboxName
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = MailboxStatus

    /// The response handler that produces this command's result.

    typealias Handler = SelectHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "select \"\(mailboxName)\"" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .select(mailboxName))
    }
}

/// - Warning: This class is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside the IMAP module, with an existing connected NIO channel:
/// let promise = channel.eventLoop.makePromise(of: SelectHandler.Result.self)
/// let handler = SelectHandler(tag: "A001", promise: promise)
/// try await channel.pipeline.addHandler(handler).get()
/// let result = promise.futureResult
/// ```
///
/// This pipeline setup requires an existing Channel named channel and an async throwing context. It
/// installs the response collector without sending a command. Its future completes only when the
/// handler processes a completion or error; the client executor normally manages writing, timeout, and
///
/// ## Purpose
///
/// Aggregates the mailbox status fields handled for `SELECT` and `EXAMINE` responses.
///
/// ## Overview
///
/// Use this shared collector for `SELECT` and `EXAMINE` because both return initial mailbox
/// state before their tagged completion. It retains EXISTS/`RECENT` counts and recognized
/// `UIDNEXT`, `UIDVALIDITY`, and `UNSEEN` codes, then resolves a MailboxStatus on tagged `OK`.
/// Other selection data, including supported flags and access mode, is forwarded but not stored.
///
/// ## Protocol context
///
/// RFC 3501 defines `UNSEEN` here as the sequence number of the first unread message.
/// The current assignment to unseenCount preserves that number under a misleading field
/// name; it must not be used as an unread-count badge. `STATUS` `UNSEEN` is the count form.
///
/// Mutable response state is intended to be used on the channel event loop.

class SelectHandler: IMAPCommandHandler, @unchecked Sendable {

    // MARK: IMAPCommandHandler
    /// The decoded inbound value accepted by this handler.

    typealias InboundIn = Response

    /// The inbound value forwarded to the next handler.

    typealias InboundOut = Response

    /// The value delivered when the command completes successfully.

    typealias Result = MailboxStatus

    /// The mailbox status fields collected from server responses.

    var status: MailboxStatus = MailboxStatus()

    /// The latest captured tagged `CLIENTBUG` diagnostic, or `nil` when absent.

    var clientBug: String? = nil

    /// The event-loop promise completed with the command result or an error.

    let promise: EventLoopPromise<Result>

    /// The client-generated tag assigned to the pending command.

    let tag: String

    /// Creates a response handler for one command.
    ///
    /// - Parameters:
    ///   - tag: The client tag assigned to the command.
    ///   - promise: The event-loop promise to complete with the result or a server error.

    required init(tag: String, promise: EventLoopPromise<Result>) {
        self.promise = promise
        self.tag = tag
    }

    /// Processes a decoded response, updates the pending result, and forwards the response.
    ///
    /// - Parameters:
    ///   - context: The channel context used to forward inbound data.
    ///   - data: A wrapped NIOIMAP response, including command completion or untagged data.

    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        let response: Response = unwrapInboundIn(data)
        clientBug = response.clientBug
        switch response {
        case .tagged(let taggedResponse):
            switch taggedResponse.state {
            case .bad(let text), .no(let text):
                promise.fail(IMAPError.commandFailed(text.text))
            case .ok:
                promise.succeed(status)
            }
        case .untagged(let payload):
            // Aggregate any `MailboxStatus` elements returned in mail server response
            switch payload {
            case .conditionalState(let status):
                switch status {
                case .ok(let responseText):
                    switch responseText.code {
                    case .uidNext(let uid):
                        self.status.nextUID = uid
                    case .uidValidity(let uid):
                        self.status.uidValidity = uid
                    case .unseen(let count):
                        self.status.unseenCount = Int(count.rawValue)
                    default:
                        break
                    }
                default:
                    break
                }
            case .mailboxData(let data):
                switch data {
                case .exists(let count):
                    status.messageCount = count
                case .recent(let count):
                    status.recentCount = count
                default:
                    break
                }
                break
            default:
                break
            }
        default:
            break
        }
        context.fireChannelRead(data)
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-SelectCommand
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
/// C: A001 SELECT "INBOX"
/// S: * FLAGS (\Seen \Answered \Flagged \Deleted \Draft)
/// S: * 8 EXISTS
/// S: * 1 RECENT
/// S: * OK [UNSEEN 3] First unseen message
/// S: * OK [UIDVALIDITY 777] UIDs valid
/// S: * OK [UIDNEXT 103] Next UID
/// S: A001 OK [READ-WRITE] SELECT completed
/// ```
///
///
/// ### Reading the syntax
///
/// `SELECT "INBOX"` makes INBOX the working mailbox for later `FETCH`, `COPY`, `STORE`, and
/// other selected-mailbox commands. Mailboxes are message containers usually shown as
/// folders; selecting one does not select a particular message. INBOX is the special
/// incoming-mail mailbox name. Quotes delimit the name as one argument.
///
/// `FLAGS` (...) lists available message-state flags: `\Seen` means read, `\Answered` replied,
/// `\Flagged` starred/flagged, `\Deleted` marked for removal, and `\Draft` unfinished.
/// `8` EXISTS means eight messages currently exist; `1` `RECENT` is the protocol's recent-arrival
/// count, not the unread count. `[UNSEEN 3]` identifies the first unread message's position.
/// `[UIDVALIDITY 777]` is the mailbox UID-generation marker, not a message `UID`; `[UIDNEXT 103]`
/// is the predicted next assigned `UID`, not a guarantee that `UID` `103` already exists.
/// `[READ-WRITE]` says this selection permits changes. Brackets enclose response codes;
/// the explanatory words after them are server prose, not additional fields.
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
/// Plain English: Open INBOX as the working mailbox, requesting read/write access for later
/// message operations.
///
/// Result: messageCount `8`, recentCount `1`, uidValidity `777`, nextUID `103`.
/// Current implementation also stores `3` in unseenCount, although this `UNSEEN` code
/// means first unseen sequence number `3`, not three unread messages. `FLAGS` and the
/// access-mode code are not retained. Use `STATUS` `UNSEEN` for an actual unread count.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
