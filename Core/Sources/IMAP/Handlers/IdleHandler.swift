// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import NIOCore
import NIOIMAP

/// - Warning: This class is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside the IMAP module, with an existing connected Channel named channel:
/// var continuation: AsyncStream<IdleEvent>.Continuation?
/// let events = AsyncStream<IdleEvent> { continuation = $0 }
/// let promise = channel.eventLoop.makePromise(of: Void.self)
/// let handler = IdleHandler(tag: "A001", promise: promise, continuation: continuation)
/// try await channel.pipeline.addHandler(handler).get()
/// ```
///
/// This illustrates collector setup in an async throwing context; it does not send IDLE or await server
/// readiness. IMAPClient.idle normally performs setup and transmission, and done ends the command.
/// Consume events only as part of that managed lifecycle.
///
/// ## Purpose
///
/// Streams unsolicited mailbox changes until `IDLE` completes or the server disconnects.
///
/// ## Overview
///
/// Use this as the long-running response consumer while IMAPClient is idling. EXISTS
/// and `RECENT` become partial status events, `EXPUNGE` becomes a position-removal event,
/// and supported simple `FETCH` attributes are grouped per message before being yielded.
/// The handler does not accumulate a full mailbox snapshot or decode streamed bodies.
///
/// ## Protocol context
///
/// RFC 2177 adds `IDLE` so the server can send changes without repeated polling; the
/// client sends `DONE` to end the command and then receives tagged completion. This handler
/// finishes the stream before resolving that completion promise. `BYE` or a fatal response
/// also yields a disconnect event and finishes the stream. A failed tagged completion
/// fails the promise, but the AsyncStream itself has no error channel.
///
/// The stream is finished before the completion promise is resolved. State is managed
/// on the channel event loop. See [RFC 2177, section
/// 3](https://www.rfc-editor.org/rfc/rfc2177.html#section-3).

class IdleHandler: IMAPCommandHandler, @unchecked Sendable {
    /// The asynchronous stream destination for mailbox change events.

    typealias Continuation = AsyncStream<IdleEvent>.Continuation

    /// - Warning: This property is not public. It is part of the internal implementation of the IMAP module and can be used only within that module. Its setter is private, so its value can be changed only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The stream destination; `nil` discards decoded events.

    private(set) var continuation: Continuation? = nil

    /// Creates an `IDLE` handler that delivers events to an asynchronous stream.
    ///
    /// - Parameters:
    ///   - tag: The tag of the long-running `IDLE` command.
    ///   - promise: The promise resolved when `IDLE` ends.
    ///   - continuation: The stream destination, or `nil` to discard events.

    convenience init(tag: String, promise: EventLoopPromise<Void>, continuation: Continuation?) {
        self.init(tag: tag, promise: promise)
        self.continuation = continuation
    }

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The decoded attributes accumulated for the current message.

    private var components: [Message.Component] = []

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The sequence number of the message currently being assembled.

    private var sequenceNumber: SequenceNumber?

    // MARK: IMAPCommandHandler
    /// The decoded inbound value accepted by this handler.

    typealias InboundIn = Response

    /// The inbound value forwarded to the next handler.

    typealias InboundOut = Response

    /// The value delivered when the command completes successfully.

    typealias Result = Void

    /// The latest captured tagged `CLIENTBUG` diagnostic, or `nil` when absent.

    var clientBug: String? = nil

    /// The event-loop promise completed with the command result or an error.

    let promise: EventLoopPromise<Result>

    /// The client-generated tag assigned to the pending command.

    let tag: String

    /// Creates an `IDLE` handler without a stream destination.
    ///
    /// - Parameters:
    ///   - tag: The `IDLE` command tag.
    ///   - promise: The promise resolved when `IDLE` ends.

    required init(tag: String, promise: EventLoopPromise<Result>) {
        self.promise = promise
        self.tag = tag
    }

    /// Translates supported server responses into stream events and forwards inbound data.
    ///
    /// - Parameters:
    ///   - context: The context used to forward the response.
    ///   - data: The wrapped NIOIMAP response.

    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        let response: Response = unwrapInboundIn(data)
        clientBug = response.clientBug
        switch response {
        case .tagged(let taggedResponse):
            // Always finish continuation first, then fulfill promise
            continuation?.finish()
            switch taggedResponse.state {
            case .bad(let text), .no(let text):
                promise.fail(IMAPError.commandFailed(text.text))
            case .ok:
                promise.succeed()
            }
        case .untagged(let payload):
            switch payload {
            case .conditionalState(let status):
                switch status {
                case .bye(let text):
                    continuation?.yield(.bye(text.text))
                    continuation?.finish()
                    promise.succeed()
                default:
                    break
                }
            case .mailboxData(let data):
                switch data {
                case .exists(let count):
                    continuation?.yield(.status(MailboxStatus(messageCount: count)))
                case .recent(let count):
                    continuation?.yield(.status(MailboxStatus(recentCount: count)))
                default:
                    break
                }
            case .messageData(let data):
                switch data {
                case .expunge(let sequenceNumber):
                    continuation?.yield(.expunge(sequenceNumber))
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
                continuation?.yield(.fetch(sequenceNumber, components))
                self.sequenceNumber = nil
                components = []
            default:
                break
            }
        case .fatal(let text):
            continuation?.yield(.bye(text.text))
            continuation?.finish()
            promise.succeed()
        default:
            break
        }
        context.fireChannelRead(data)
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Handlers-IdleHandler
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
/// C: A001 IDLE
/// S: + idling
/// S: * 9 EXISTS
/// S: * 2 EXPUNGE
/// S: * 3 FETCH (FLAGS (\Seen))
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: DONE
/// S: A001 OK IDLE completed
/// ```
///
/// #### Example 3
///
/// ```imap
/// S: * BYE Session ended
/// ```
///
///
/// ### Reading the syntax
///
/// Assume a mailbox (the server message container usually shown as a folder) was
/// selected before this excerpt. `IDLE` has no arguments and waits for changes there.
/// + idling is a continuation: the server is ready to keep the command open, not done.
/// `DONE` is the client's continuation response ending that wait; it has no separate tag.
///
/// `9` EXISTS announces a total of nine messages. `2` `EXPUNGE` removes current position `2`,
/// shifting later positions. `3` `FETCH` after that refers to the then-current position `3`;
/// `FLAGS` (`\Seen`) means that message is read. Parentheses group flags; the backslash
/// marks a system flag. These positions are sequence numbers, not stable message UIDs.
/// `BYE` Session ended says the server is ending the connection. The tagged `OK` completes
/// `IDLE`; it is not a new-mail event or a command to fetch the ninth message.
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
/// Illustrative input and mapping; server text and identifiers can vary.
///
/// Illustrative session; `C:`/`S:` are explanatory prefixes, not wire bytes.
/// Plain English: Start waiting for server changes to the selected mailbox; there are no
/// arguments.
/// Plain English: End the already pending `IDLE` command; `DONE` is a continuation response with
/// no new command tag.
///
/// Stream events: status(messageCount: `9`), expunge(`2`), fetch(`3`, [flags containing Seen]).
/// The continuation response is not exposed as an IdleEvent. Tagged `OK` finishes the
/// stream and resolves the promise. Unlike `NOOP`, count events are yielded immediately.
///
/// The handler yields bye(`"Session ended"`), finishes the stream, and resolves its promise.
/// Streamed body bytes are not assembled by this handler; only supported simple `FETCH`
/// attributes become components.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
