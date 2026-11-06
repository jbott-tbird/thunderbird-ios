// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import NIOCore
import NIOIMAP

/// Requests the feature tokens advertised by the server.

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
        TaggedCommand(tag: tag, command: .capability)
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
