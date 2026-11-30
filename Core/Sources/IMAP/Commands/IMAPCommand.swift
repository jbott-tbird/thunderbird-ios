// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import Foundation
import MIME
import NIOCore
import NIOIMAP

/// - Warning: This protocol is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside the IMAP module: preview the wire representation without sending it.
/// func wireCommand<C: IMAPCommand>(_ command: C) -> TaggedCommand {
///     command.tagged("A001")
/// }
///
/// // Representative IMAP encoding; tagging alone sends nothing.
/// // C: A001 CAPABILITY
/// // The encoded command ends with CRLF; A001 is its request tag.
///
/// let wire = wireCommand(CapabilityCommand())
///
/// // Separately, inside an async throwing IMAPClient instance method
/// // in IMAPClient.swift, after connecting:
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 CAPABILITY
/// // S: * CAPABILITY IMAP4rev1 IDLE
/// // S: A001 OK CAPABILITY completed
///
/// let advertised = try await execute(command: CapabilityCommand())
/// print(advertised.contains(.idle)) // true for these replies
/// ```
///
/// Inside the IMAP module, a generic helper can accept any conforming command while retaining its typed
/// result/handler contract. Tagging alone does not send the command.
///
/// ## Purpose
///
/// A typed IMAP command that pairs its wire representation with a response handler.
///
/// ## Overview
///
/// Use this contract to add an operation without teaching IMAPClient.execute how to
/// parse every response type. A command supplies its wire representation, readable name,
/// timeout, result type, and a matching handler. The executor creates a promise, installs
/// the handler, sends the tagged command, and waits for that typed result.
///
/// ## Protocol context
///
/// RFC 3501 assigns client-generated tags to commands and uses tagged replies for their
/// completion; untagged replies carry data or unsolicited updates. This protocol models
/// the command/collector pairing, not a complete session state machine or concurrency
/// scheduler. The handlers currently retain tags without checking them on every reply.
///
/// The result must be sendable because it is delivered through an NIO event-loop promise.

protocol IMAPCommand: CustomStringConvertible, Equatable where Result: Sendable {
    /// The value delivered when the command completes successfully.

    associatedtype Result

    /// The response handler that produces this command's result.

    associatedtype Handler: IMAPCommandHandler where Handler.Result == Result

    /// The readable command name used in logs and error descriptions.

    var name: String { get }

    /// The command timeout interval in seconds; defaults to 60.

    var timeout: Int64 { get }  // Seconds

    /// Builds the protocol command for transmission.
    ///
    /// - Parameter tag: The client-generated command identifier.
    /// - Returns: A tagged NIOIMAP command.

    func tagged(_ tag: String) -> TaggedCommand  // NIOIMAP command
    func handler(tag: String, promise: EventLoopPromise<Result>) -> Handler  // Handler for one execution
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let command = CapabilityCommand()
/// let timeoutSeconds = command.timeout
/// let label = command.description
/// ```
///
/// Inside the IMAP module, a concrete command inherits the shared timeout and readable description
/// without defining them itself.
///
/// ## Purpose
///
/// Provides the default command timeout and a readable command description.
///
/// ## Overview
///
/// Use the shared implementation when a command does not need a special timeout or
/// description. timeout supplies 60 seconds, while description appends command to the
/// readable name for diagnostics. These defaults are local execution policy, not values
/// sent to the server or limits required by an IMAP RFC.

extension IMAPCommand {

    // MARK: IMAPCommand
    /// The command timeout interval in seconds; defaults to 60.

    var timeout: Int64 { .timeout }

    /// A readable representation for display and logging.

    var description: String { "\(name) command" }

    // Most handlers need nothing from the command they serve. A command whose handler does (`AuthenticateCommand`
    // tells its handler how to answer a server challenge) provides its own implementation.
    func handler(tag: String, promise: EventLoopPromise<Result>) -> Handler {
        Handler(tag: tag, promise: promise)
    }
}

/// - Warning: This protocol is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// func completion<H: IMAPCommandHandler>(of handler: H) -> EventLoopFuture<H.Result> {
///     handler.promise.futureResult
/// }
/// ```
///
/// Inside the IMAP module, obtain the typed future of an existing installed handler. This observes its
/// result rather than sending a command or creating an independent promise.
///
/// ## Purpose
///
/// An inbound handler that delivers a command result through an event-loop promise.
///
/// ## Overview
///
/// Use this contract for the NIO inbound collector associated with a typed command.
/// The handler owns the promise that bridges event-loop callbacks to an awaited result,
/// retains the command tag, and optionally captures a `CLIENTBUG` diagnostic for logging.
/// ChannelInboundHandler and RemovableChannelHandler supply the pipeline lifecycle.
///
/// ## Protocol context
///
/// RFC 3501 distinguishes server data from completion replies, while RFC 5530 defines
/// additional diagnostic codes. Each implementation must decide what to collect and
/// when to resolve its promise. This interface alone does not match tags, serialize
/// commands, or guarantee that every valid response is supported.
///
/// Handlers retain the command tag and any `CLIENTBUG` diagnostic for logging.

protocol IMAPCommandHandler: ChannelInboundHandler, RemovableChannelHandler, Sendable where Result: Sendable {
    /// The value delivered when the command completes successfully.

    associatedtype Result

    /// Creates a handler for a pending command.
    ///
    /// - Parameters:
    ///   - tag: The command identifier.
    ///   - promise: The promise that receives the decoded result or error.

    init(tag: String, promise: EventLoopPromise<Result>)

    /// The event-loop promise completed with the command result or an error.

    var promise: EventLoopPromise<Result> { get }

    /// The client-generated tag assigned to the pending command.

    var tag: String { get }

    /// The latest captured tagged `CLIENTBUG` diagnostic, or `nil` when absent.

    var clientBug: String? { get set }
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// func reportError<H: IMAPCommandHandler>(
///     to handler: H,
///     context: ChannelHandlerContext,
///     error: any Error
/// ) {
///     handler.errorCaught(context: context, error: error)
/// }
/// ```
///
/// Pipeline-level illustration inside the IMAP module: context must belong to this installed handler.
/// NIO normally invokes errorCaught itself; application code should use the client API rather than
/// manually dispatching channel callbacks.
///
/// ## Purpose
///
/// Propagates channel errors and removes failed command handlers.
///
/// ## Overview
///
/// Use this shared error callback so a transport/parser error releases the waiting
/// command rather than leaving its future unresolved. It fails the promise, requests
/// handler removal, and forwards the error so the rest of the pipeline can react.
///
/// This is [SwiftNIO](https://github.com/apple/swift-nio) channel error handling, not parsing a server
/// `NO` or `BAD` response.
/// Those protocol failures are handled by each command collector's channelRead path.

extension IMAPCommandHandler {

    // MARK: IMAPCommandHandler
    /// Fails the result, removes this handler, and forwards the error.
    ///
    /// - Parameters:
    ///   - context: The channel context for pipeline removal and error propagation.
    ///   - error: The transport or decoding error.

    func errorCaught(context: ChannelHandlerContext, error: any Error) {
        promise.fail(error)
        context.pipeline.removeHandler(self, promise: nil)
        context.fireErrorCaught(error)
    }
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// func deliverCompletion(
///     to handler: VoidResultHandler,
///     context: ChannelHandlerContext,
///     response: Response
/// ) {
///     handler.channelRead(context: context, data: NIOAny(response))
/// }
/// ```
///
/// Pipeline-level illustration inside the IMAP module, using the context of an installed handler and a
/// decoded response. The shared implementation interprets the response, resolves its promise, removes
/// the handler, and forwards the data. NIO normally performs this callback dispatch.
///
/// ## Purpose
///
/// Resolves commands that return no payload, then removes the handler.
///
/// ## Overview
///
/// Use this only for commands whose expected reply can be handled without collecting
/// message or mailbox payloads. A tagged `OK` succeeds, `NO`/`BAD` fails, and accepted untagged
/// conditional states can also succeed. The handler removes itself after processing that
/// response and forwards the original data to later pipeline handlers.
///
/// ## Protocol context
///
/// RFC 3501 permits untagged updates before completion, so this shortcut has limits:
/// `FETCH`/`EXPUNGE` data is currently unexpected, and a conditional `BYE` can resolve a result
/// before the tagged completion. A command returning Void can still need a richer handler
/// if its legal response stream contains those additional payloads.
///
/// Unexpected responses fail the promise; successful conditional or tagged responses complete it.

extension IMAPCommandHandler where InboundIn == Response, Result == Void {

    // MARK: IMAPCommandHandler
    /// Completes a payload-free command from a decoded server response.
    ///
    /// - Parameters:
    ///   - context: The channel context used to remove the handler and forward the response.
    ///   - data: The wrapped NIOIMAP response.

    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        let response: Response = unwrapInboundIn(data)
        clientBug = response.clientBug
        switch response {
        case .tagged(let taggedResponse):
            switch taggedResponse.state {
            case .bad(let text), .no(let text):
                promise.fail(IMAPError.unexpectedResponse(text))
            case .ok:
                promise.succeed(())
            }
        case .untagged(let payload):
            switch payload {
            case .conditionalState(let status):
                switch status {
                case .bad(let text), .no(let text):
                    promise.fail(IMAPError.unexpectedResponse(text))
                default:
                    promise.succeed()
                }
            default:
                promise.fail(IMAPError.unexpectedResponse(response.debugDescription))
            }
        default:
            promise.fail(IMAPError.unexpectedResponse(response.debugDescription))
        }
        context.pipeline.removeHandler(self, promise: nil)
        context.fireChannelRead(data)
    }
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let seconds: Int64 = .timeout
/// let delay = TimeAmount.seconds(seconds)
/// ```
///
/// Inside the IMAP module, reuse the shared command timeout when scheduling an event-loop deadline.
/// This obtains the duration; it does not schedule a task by itself.
///
/// ## Purpose
///
/// Defines the default IMAP command timeout in seconds.
///
/// ## Overview
///
/// Use the 60-second value when scheduling ordinary command deadlines or the IDLE-start
/// deadline. It expresses seconds and is shared for consistent client behavior; the
/// executor clamps command timeouts to at least one second. No IMAP RFC requires this
/// particular value, and it is not the server's advertised inactivity timeout.

extension Int64 {
    /// The command timeout interval in seconds; defaults to 60.

    static let timeout: Self = 60  // Practical default
}

// TODO: Delete once NIOIMAP handling of [CLIENTBUG] benchmarked and confirmed
/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// func clientDiagnostic(in response: Response) -> String? {
///     response.clientBug
/// }
/// ```
///
/// Inside the IMAP module, inspect an existing decoded response. The result is diagnostic text only for
/// the tagged CLIENTBUG form handled by this accessor.
///
/// ## Purpose
///
/// Extracts tagged `CLIENTBUG` diagnostics for command logging.
///
/// ## Overview
///
/// Use this to inspect a tagged `CLIENTBUG` response without failing an otherwise
/// successful command solely because the diagnostic exists. Only tagged responses
/// with that exact code produce text; all other response kinds return nil.
///
/// ## Protocol context
///
/// RFC 5530 uses `CLIENTBUG` to report a client command that violates protocol rules;
/// it is more specific than arbitrary human-readable status text. The extractor is a
/// debugging aid and does not repair, retry, or validate the command that caused it.
///
/// See [RFC 5530, section 3](https://www.rfc-editor.org/rfc/rfc5530.html#section-3).

extension Response {
    /// The diagnostic text when this response is tagged and carries `CLIENTBUG`, or `nil` otherwise.

    var clientBug: String? {
        switch self {
        case .tagged(let response):
            guard response.state.responseText.code == .clientBug else { fallthrough }
            return response.state.responseText.text
        default:
            return nil
        }
    }
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// func text(from state: TaggedResponse.State) -> ResponseText {
///     state.responseText
/// }
/// ```
///
/// Inside the IMAP module, extract the response text from an existing OK, NO, or BAD state without
/// repeating a switch.
///
/// ## Purpose
///
/// Exposes response text consistently for `OK`, `NO`, and `BAD` completions.
///
/// ## Overview
///
/// Use this accessor when code needs the response text and optional code regardless
/// of whether completion was `OK`, `NO`, or `BAD`. It preserves that payload without choosing
/// success/failure or interpreting the bracketed code.
///
/// ## Protocol context
///
/// RFC 3501 puts response text on all three completion states. This helper lets the
/// `CLIENTBUG` extractor share that common representation instead of repeating switches.

extension TaggedResponse.State {
    /// The server text and optional response code carried by any tagged completion state.

    var responseText: ResponseText {
        switch self {
        case .bad(let responseText), .no(let responseText), .ok(let responseText): responseText
        }
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-IMAPCommand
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
/// C: A001 CAPABILITY
/// S: * CAPABILITY IMAP4rev1 IDLE
/// S: A001 OK CAPABILITY completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// S: A002 NO [CLIENTBUG] Invalid client argument
/// ```
///
///
/// ### Reading the syntax
///
/// `CAPABILITY` is an argument-free request for feature tokens; `IMAP4rev1` and `IDLE` name
/// features, not mailboxes or messages. A mailbox is a server container usually shown
/// as a folder, and this discovery request does not require a selected mailbox.
///
/// `A002` `NO` `[CLIENTBUG]` Invalid client argument is a failed completion for tag `A002`.
/// `NO` means the operation was refused; `[CLIENTBUG]` is a structured diagnostic code;
/// Invalid client argument is explanatory prose. The tag associates the reply with a
/// request even though that separate request is not shown in this excerpt.
/// A channel error is a local networking/parser event, not a server line beginning `S:`.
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
/// Illustrative inputs and current mappings; server text and identifiers may vary.
///
/// Plain English: Ask for supported feature tokens; this command has no arguments and selects
/// no folder.
/// A typed CapabilityCommand chooses CapabilityHandler, whose promise yields two tokens.
/// The untagged record carries data; the tagged record supplies completion.
///
/// TaggedResponse.State.responseText exposes the code and text, and response.clientBug
/// returns Invalid client argument. The code is not a capability or a message field.
/// An untagged response does not produce a value from the current clientBug extractor.
///
/// A channel decoding error triggers errorCaught: fail promise, remove handler, forward error.
/// The shared Void handler accepts tagged `OK` but rejects an untagged `EXPUNGE` payload;
/// Result == Void does not imply that every response of the command is supported.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
