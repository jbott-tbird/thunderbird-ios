// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import Foundation
import NIOCore
import NIOIMAPCore

/// - Warning: This struct is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside an async throwing IMAPClient instance method in IMAPClient.swift,
/// // after connecting and authenticating.
/// // Read identifiers and flags using current message positions 2 through 3.
/// try await select(mailbox: MailboxName("INBOX"))
/// let positions = MessageIdentifierRange<SequenceNumber>(2...3)
/// let messages = SequenceSet(range: positions)
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 FETCH 2:3 (UID FLAGS)
/// // S: * 2 FETCH (UID 101 FLAGS (\Seen))
/// // S: * 3 FETCH (UID 102 FLAGS ())
/// // S: A001 OK FETCH completed
///
/// let command = FetchCommand(messages, attributes: [.uid, .flags])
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
/// site in the IMAP module: `let fetched = try await client.fetch(messages, attributes: [.uid,
/// .flags])`.
///
/// ## Purpose
///
/// Fetches attributes and body data for messages identified by sequence number.
///
/// ## Overview
///
/// Use this after selecting a mailbox to load metadata, headers, or body sections for
/// known message positions. The requested attributes determine which Message fields
/// can be populated; `FETCH` does not automatically return a complete message.
///
/// ## Protocol context
///
/// RFC 3501 defines `FETCH` as one or more untagged message responses followed by a tagged
/// completion. FetchHandler combines attributes and supported streamed body literals
/// into Message values keyed by the response sequence number. Positions can shift after
/// an expunge, so use the `UID` variant when addressing messages by cached stable identifiers.
///
/// See [RFC 3501, section 6.4.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.5).

struct FetchCommand: IMAPCommand {
    /// The nonempty message identifier set in the selected mailbox.

    let identifiers: MessageIdentifierSetNonEmpty<SequenceNumber>

    /// The message or mailbox attributes requested by the command.

    let attributes: [FetchAttribute]

    /// Creates the `FETCH` command.
    ///
    /// - Parameters:
    ///   - identifiers: A nonempty set of message identifiers in the selected mailbox.
    ///   - attributes: The attributes to request for each message or mailbox.

    init(_ identifiers: MessageIdentifierSetNonEmpty<SequenceNumber>, attributes: [FetchAttribute]) {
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
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .fetch(.set(identifiers), attributes, []))
    }
}

/// - Warning: This class is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside the IMAP module, with an existing connected NIO channel:
/// let promise = channel.eventLoop.makePromise(of: FetchHandler.Result.self)
/// let handler = FetchHandler(tag: "A001", promise: promise)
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
/// Assembles `FETCH` attributes and complete streamed literals into messages keyed by sequence number.
///
/// ## Overview
///
/// Use this for both `FETCH` and `UID FETCH` to turn NIOIMAP's incremental callbacks into
/// complete domain snapshots. A start callback supplies the sequence number, simple
/// attributes become Message.Component values, and a finish callback stores the message.
/// Body literals may arrive across many buffers; only supported body sections with the
/// expected byte count become body-part components.
///
/// ## Protocol context
///
/// RFC 3501 permits multiple `FETCH` responses before the tagged completion. The handler
/// returns its dictionary on `OK` and fails on `NO` or `BAD`. It skips attributes the component
/// decoder cannot represent and does not use response tags to isolate concurrent commands.
///
/// Mutable response state is intended to be used on the channel event loop.

class FetchHandler: IMAPCommandHandler, @unchecked Sendable {
    /// The fetched message snapshots keyed by sequence number.

    var messages: Result = [:]

    /// Whether a `FETCH` literal is currently being assembled.

    var isStreaming: Bool { streaming != nil }

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The current literal kind, accumulated bytes, and expected byte count.

    private var streaming: (kind: StreamingKind, data: Data, byteCount: Int)?

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The sequence number of the message currently being assembled.

    private var sequenceNumber: SequenceNumber?

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The decoded attributes accumulated for the current message.

    private var components: [Message.Component] = []

    // MARK: IMAPCommandHandler
    /// The decoded inbound value accepted by this handler.

    typealias InboundIn = Response

    /// The inbound value forwarded to the next handler.

    typealias InboundOut = Response

    /// The value delivered when the command completes successfully.

    typealias Result = [SequenceNumber: Message]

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
                promise.succeed(messages)
            }
        case .fetch(let response):
            switch response {
            case .start(let sequenceNumber):
                self.sequenceNumber = sequenceNumber
            case .simpleAttribute(let attribute):
                guard let component: Message.Component = Message.Component(attribute) else { break }
                components.append(component)
            case .streamingBegin(let kind, let byteCount):
                streaming = (kind, Data(), byteCount)
            case .streamingBytes(let bytes):
                streaming?.data.append(Data(bytes.readableBytesView))
            case .streamingEnd:
                if let streaming {
                    switch streaming.kind {
                    case .body(let section, _):
                        guard streaming.data.count == streaming.byteCount else { break }
                        components.append(.bodyPart(section, streaming.data))
                    default:
                        break
                    }
                }
                streaming = nil
            case .finish:
                if let sequenceNumber {
                    messages[sequenceNumber] = Message(components)
                }
                sequenceNumber = nil
                components = []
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
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-FetchCommand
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
/// C: A001 FETCH 2 (UID FLAGS)
/// S: * 2 FETCH (UID 101 FLAGS (\Seen))
/// S: A001 OK FETCH completed
/// ```
///
///
/// ### Reading the syntax
///
/// Assume a mailbox (the message container shown as a folder) was selected earlier.
/// `FETCH` reads requested message data from that mailbox. The `2` argument is the current
/// second message, not `UID` `2`. Parentheses group the requested fields: `UID` asks for its
/// mailbox identifier and `FLAGS` asks for its state markers.
///
/// In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `2` is the response's sequence position, `101` is
/// the `UID`, and `\Seen` marks the message as read. A backslash identifies a system flag;
/// it is protocol text rather than a Swift escape here. An empty `FLAGS` () list would
/// mean no flags. A range such as `2:5` requests positions `2`, `3`, `4`, and `5` inclusive.
/// A body literal is a counted byte payload; its {n} prefix states the number of bytes,
/// which may contain line breaks and need not arrive in a single network buffer.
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
/// Plain English: Read the second message's `UID` and flags in the selected mailbox; no body
/// text is requested.
///
/// Result: dictionary key `2` maps to a Message with uid `101` and the Seen flag.
/// The leading `2` is a sequence number, not a `UID`. Other fields retain defaults
/// because this request did not supply an envelope or body.
///
/// Streamed `BODY` data arrives as begin/byte-chunk/end callbacks. The handler accepts
/// body bytes only when their accumulated count equals the advertised literal size.
/// Unsupported attributes are skipped; a malformed body structure produces no component.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
