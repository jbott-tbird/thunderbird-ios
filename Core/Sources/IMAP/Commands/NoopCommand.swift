// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import Foundation
import NIOCore
import NIOIMAP

/// - Warning: This struct is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside an async throwing IMAPClient instance method in IMAPClient.swift,
/// // after connecting and authenticating.
/// // Poll for changes to a selected INBOX while IDLE is inactive.
/// try await select(mailbox: MailboxName("INBOX"))
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 NOOP
/// // S: * 9 EXISTS
/// // S: A001 OK NOOP completed
///
/// let command = NoopCommand()
///
/// // Send the command and wait for completion; failures throw.
/// let events = try await execute(command: command)
/// for event in events {
///     print(event)
/// }
/// // For this reply, the events include a mailbox status with messageCount 9.
/// // An OK with no supported updates produces an empty event array.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `let events = try await client.noop()`; this method also rejects polling during IDLE.
///
/// ## Purpose
///
/// Polls for unsolicited mailbox changes without changing the selected mailbox.
///
/// ## Overview
///
/// Use this to poll for mailbox changes when `IDLE` is not running, or to let the server
/// report pending updates during an otherwise quiet session. `NOOP` performs no explicit
/// mailbox mutation, but its replies can describe changes made elsewhere.
///
/// ## Protocol context
///
/// RFC 3501 allows unsolicited status and message updates during `NOOP`. NoopHandler
/// collects supported expunge, `FETCH`, disconnect, and message-count events and returns
/// an array when the tagged command completes. A successful poll can return an empty
/// array. This client blocks `NOOP` while its idle handler is installed.
///
/// See [RFC 3501, section 6.1.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.1.2).

struct NoopCommand: IMAPCommand {

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = [IdleEvent]

    /// The response handler that produces this command's result.

    typealias Handler = NoopHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "noop" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .noop)
    }
}

/// - Warning: This class is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside the IMAP module, with an existing connected NIO channel:
/// let promise = channel.eventLoop.makePromise(of: NoopHandler.Result.self)
/// let handler = NoopHandler(tag: "A001", promise: promise)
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
/// Collects mailbox changes received while a `NOOP` command is in flight.
///
/// ## Overview
///
/// Use this for a bounded poll that returns the same event vocabulary as `IDLE`. `EXPUNGE`
/// and supported `FETCH` updates are appended as they arrive; EXISTS and `RECENT` update a
/// partial MailboxStatus that is appended only when tagged `OK` completes the poll.
/// `BYE` and fatal responses add disconnect events, while `NO` or `BAD` fails the promise.
///
/// ## Protocol context
///
/// RFC 3501 allows unsolicited mailbox responses during ordinary commands. This collector
/// handles the subset represented by IdleEvent and nonstreaming Message.Component values;
/// it does not reconstruct streamed bodies or return a full synchronized mailbox.
///
/// Mutable response state is intended to be used on the channel event loop.

class NoopHandler: IMAPCommandHandler, @unchecked Sendable {
    /// - Warning: This property is not public. It is part of the internal implementation of the IMAP module and can be used only within that module. Its setter is private, so its value can be changed only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The mailbox events collected during this poll.

    private(set) var events: [IdleEvent] = []

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The decoded attributes accumulated for the current message.

    private var components: [Message.Component] = []

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The sequence number of the message currently being assembled.

    private var sequenceNumber: SequenceNumber?

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The mailbox status fields collected from server responses.

    private var status: MailboxStatus = MailboxStatus()

    // MARK: IMAPCommandHandler
    /// The decoded inbound value accepted by this handler.

    typealias InboundIn = Response

    /// The inbound value forwarded to the next handler.

    typealias InboundOut = Response

    /// The value delivered when the command completes successfully.

    typealias Result = [IdleEvent]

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
                if !status.isEmpty {
                    events.append(.status(status))
                }
                promise.succeed(events)
            }
        case .untagged(let payload):
            switch payload {
            case .conditionalState(let status):
                switch status {
                case .bye(let text):
                    events.append(.bye(text.text))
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
            case .messageData(let data):
                switch data {
                case .expunge(let sequenceNumber):
                    events.append(.expunge(sequenceNumber))
                default:
                    break
                }
            default:
                break
            }
        case .fetch(let response):
            switch response {
            case .start(let sequenceNumber):
                self.sequenceNumber = sequenceNumber
                components = []
            case .simpleAttribute(let attribute):
                guard let component: Message.Component = Message.Component(attribute) else { break }
                components.append(component)
            case .finish:
                guard let sequenceNumber, !components.isEmpty else { break }
                events.append(.fetch(sequenceNumber, components))
                self.sequenceNumber = nil
                components = []
            default:
                break
            }
        case .fatal(let text):
            events.append(.bye(text.text))
        default:
            break
        }
        context.fireChannelRead(data)
    }
}

/// - Warning: This extension is not public. It groups IMAP implementation helpers whose default access is limited to this Swift source file.
///
/// ## Swift usage
///
/// ```swift
/// let update = MailboxStatus(messageCount: 0)
/// let hasCounts = !update.isEmpty
/// ```
///
/// Only in NoopCommand.swift. A present zero message count is an update, so hasCounts is true; nil
/// counts would mean no count fields were collected.
///
/// ## Purpose
///
/// Detects whether polling collected either of the supported message counters.
///
/// ## Overview
///
/// Use this to avoid appending an empty count update to a `NOOP` result. Only messageCount
/// and recentCount participate because those are the fields this poll collector updates.
/// A zero count is present data and is not empty. Other MailboxStatus fields are outside
/// this helper's definition of emptiness; it is not a general status-equality check.

private extension MailboxStatus {
    /// Whether both message and recent counts are absent; other status fields are ignored.

    var isEmpty: Bool { messageCount == nil && recentCount == nil }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-NoopCommand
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
/// C: A001 NOOP
/// S: * 9 EXISTS
/// S: * 2 EXPUNGE
/// S: * 3 FETCH (FLAGS (\Seen))
/// S: A001 OK NOOP completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A002 NOOP
/// S: A002 OK NOOP completed
/// ```
///
///
/// ### Reading the syntax
///
/// `NOOP` has no arguments and makes no explicit mailbox change; it gives the server an
/// opportunity to report changes. Assume a working mailbox (folder-like message container)
/// was selected earlier so the message positions in these updates have context.
///
/// `9` EXISTS means nine messages exist at that point in the response stream. `2` `EXPUNGE`
/// means the message at position `2` was removed, shifting later positions down. The
/// following `3` `FETCH` refers to position `3` as it exists after that removal, and `FLAGS`
/// (`\Seen`) means that message is read. Parentheses group state flags; `\Seen` is a system
/// flag, not a mailbox name. These prefixes are positions, not stable UIDs.
/// The next `NOOP` with only `OK` means polling succeeded without a reported change.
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
/// Plain English: Poll for pending changes without an explicit mailbox mutation; there are no
/// arguments.
///
/// Result: expunge(`2`), fetch(`3`, [flags containing Seen]), then status(messageCount: `9`).
/// This collector appends its accumulated count status only at tagged completion,
/// so the returned event order is not a verbatim replay of the wire order.
///
/// Plain English: Poll for pending changes without an explicit mailbox mutation; there are no
/// arguments.
/// Result: an empty event array; successful polling does not guarantee a change.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
