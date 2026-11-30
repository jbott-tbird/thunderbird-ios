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
/// // after connecting; authentication is not required.
/// // Discover server features; this does not log in or select a mailbox.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 CAPABILITY
/// // S: * CAPABILITY IMAP4rev1 IDLE OBJECTID
/// // S: A001 OK CAPABILITY completed
///
/// let command = CapabilityCommand()
///
/// // Send the command and wait for completion; failures throw.
/// let advertised = try await execute(command: command)
/// capabilities = Set(advertised)
/// print(capabilities.contains(.idle))
/// // For these replies, the cache contains IDLE and the print outputs true.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public
/// `client.connect()` refreshes capabilities automatically; inspect `client.capabilities` afterward.
///
/// ## Purpose
///
/// Requests the feature tokens advertised by the server.
///
/// ## Overview
///
/// Use this before choosing optional fetch attributes or authentication mechanisms, and
/// when refreshing the feature cache after connection or authentication. Each advertised
/// word becomes a separate Capability; the response does not contain mailbox contents.
///
/// ## Protocol context
///
/// RFC 3501 defines `CAPABILITY` as feature discovery: an untagged list carries the data,
/// then a tagged `OK` completes the request. CapabilityHandler returns the collected
/// array on `OK` and fails it on `NO` or `BAD`. Exact token spelling is preserved.
///
/// See [RFC 3501, section 6.1.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.1.1).

struct CapabilityCommand: IMAPCommand {

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = [Capability]

    /// The response handler that produces this command's result.

    typealias Handler = CapabilityHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "capability" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .capability)
    }
}

/// - Warning: This class is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside the IMAP module, with an existing connected NIO channel:
/// let promise = channel.eventLoop.makePromise(of: CapabilityHandler.Result.self)
/// let handler = CapabilityHandler(tag: "A001", promise: promise)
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
/// Collects untagged capability data and resolves authentication or `CAPABILITY` results.
///
/// ## Overview
///
/// Use this when a command can produce a capability list, including `CAPABILITY` and
/// the authentication wrappers. Each untagged capability payload replaces the collected
/// list; the tagged `OK` delivers that list through the promise, while `NO` or `BAD` fails it.
///
/// ## Protocol context
///
/// RFC 3501 distinguishes untagged `CAPABILITY` data from a bracketed `CAPABILITY` response
/// code on an `OK` reply. This handler collects only the former, so successful authentication
/// can return an empty array even when the server put capabilities in its `OK` code.
/// All responses continue down the pipeline; this handler does not filter completion
/// responses by its stored tag, so that tag alone does not provide command isolation.
///
/// Mutable response state is intended to be used on the channel event loop.

class CapabilityHandler: IMAPCommandHandler, @unchecked Sendable {

    // MARK: IMAPCommandHandler
    /// The decoded inbound value accepted by this handler.

    typealias InboundIn = Response

    /// The inbound value forwarded to the next handler.

    typealias InboundOut = Response

    /// The value delivered when the command completes successfully.

    typealias Result = [Capability]

    /// The server feature tokens collected from capability responses.

    var capabilities: Result = []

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
                promise.succeed(capabilities)
            }
        case .untagged(let payload):
            switch payload {
            case .capabilityData(let capabilities):
                self.capabilities = capabilities.map { Capability($0) }
            default:
                break
            }
        default:
            break
        }
        context.fireChannelRead(data)
    }
}

///

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-CapabilityCommand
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
/// S: * CAPABILITY IMAP4rev1 IDLE AUTH=PLAIN
/// S: A001 OK CAPABILITY completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A001 CAPABILITY
/// S: A001 NO Capability lookup unavailable
/// ```
///
///
/// ### Reading the syntax
///
/// `CAPABILITY` has no arguments. It asks which protocol features the server supports;
/// it neither lists folders nor fetches messages. Mailboxes (the folder-like message
/// containers) are discovered separately with `LIST`. No selected mailbox is required.
///
/// In * `CAPABILITY` `IMAP4rev1` `IDLE` `AUTH=PLAIN`, each word is one feature token. `IMAP4rev1`
/// names the base revision; `IDLE` advertises pushed notifications; `AUTH=PLAIN` advertises
/// a login mechanism. = connects a capability name to its parameter, not credentials.
/// `OK` confirms discovery completed; `NO` with explanatory text reports a refused request.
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
/// Plain English: Ask for supported feature tokens; this command has no arguments and selects
/// no folder.
///
/// Result: three Capability values with rawValue `IMAP4rev1`, `IDLE`, and `AUTH=PLAIN`.
/// The leading * `CAPABILITY` labels the data response; `A001` identifies completion.
///
/// Result at the handler: IMAPError.commandFailed with the server text; no array.
/// The client's execute method wraps handler failures as a command-level failure.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
