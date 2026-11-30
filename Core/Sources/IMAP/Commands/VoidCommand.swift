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
/// // after connecting and authenticating to a server supporting UNSELECT.
/// // Leave a selected mailbox without expunging deleted messages.
/// try await select(mailbox: MailboxName("INBOX"))
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 UNSELECT
/// // S: A001 OK UNSELECT completed
///
/// let command = VoidCommand(.unselect)
///
/// // Send the command and wait for completion; failures throw.
/// try await execute(command: command)
/// // There is no result payload; select a mailbox again before fetching messages.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `try await client.unselect()`.
///
/// ## Purpose
///
/// Wraps an NIOIMAP command whose result indicates only success or failure.
///
/// ## Overview
///
/// Use this for NIOIMAP operations with no domain payload, such as CLOSE, `EXPUNGE`,
/// `UNSELECT`, or `LOGOUT`. The wrapper supplies the standard command timeout and handler
/// selection without introducing a separate command type for each operation.
///
/// ## Protocol context
///
/// RFC 3501 distinguishes tagged completion from untagged data. This wrapper's narrow
/// shared handler does not support every valid response of these operations; for example,
/// `EXPUNGE` message notifications are currently treated as unexpected. Result is Void,
/// not a list of deleted messages or a connection-shutdown acknowledgement.

struct VoidCommand: IMAPCommand {
    /// The underlying NIOIMAP command to transmit.

    let command: Command

    /// Creates the VOID command.
    ///
    /// - Parameter command: The NIOIMAP command to wrap.

    init(_ command: Command) {
        self.command = command
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = Void

    /// The response handler that produces this command's result.

    typealias Handler = VoidResultHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { command.debugDescription.lowercased() }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: command)
    }
}

/// - Warning: This class is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside the IMAP module, with an existing connected NIO channel:
/// let promise = channel.eventLoop.makePromise(of: VoidResultHandler.Result.self)
/// let handler = VoidResultHandler(tag: "A001", promise: promise)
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
/// Uses the shared command handler implementation to resolve commands with no payload.
///
/// ## Overview
///
/// Use this as the Handler for commands whose typed result is Void. This class stores
/// the promise and tag; the constrained IMAPCommandHandler extension implements parsing.
/// Tagged `OK` or an accepted untagged conditional status resolves success, while tagged
/// `NO`/`BAD` and unexpected payloads fail it. The handler removes itself after that response.
///
/// This is an implementation shortcut rather than the full RFC 3501 command lifecycle:
/// a `BYE` conditional response can resolve before tagged completion, and unsolicited
/// `FETCH`/`EXPUNGE` data can cause failure even if the server performed the operation.
///
/// Mutable response state is intended to be used on the channel event loop.

class VoidResultHandler: IMAPCommandHandler, @unchecked Sendable {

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

    /// Creates a response handler for one command.
    ///
    /// - Parameters:
    ///   - tag: The client tag assigned to the command.
    ///   - promise: The event-loop promise to complete with the result or a server error.

    required init(tag: String, promise: EventLoopPromise<Result>) {
        self.promise = promise
        self.tag = tag
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-VoidCommand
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
/// C: A001 UNSELECT
/// S: A001 OK UNSELECT completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A002 EXPUNGE
/// S: * 2 EXPUNGE
/// S: A002 OK EXPUNGE completed
/// ```
///
/// #### Example 3
///
/// ```imap
/// C: A003 LOGOUT
/// S: * BYE Logging out
/// S: A003 OK LOGOUT completed
/// ```
///
///
/// ### Reading the syntax
///
/// `UNSELECT`, `EXPUNGE`, and `LOGOUT` take no arguments here. `UNSELECT` releases the working
/// mailbox without removing Deleted messages. `EXPUNGE` permanently removes messages marked
/// `\Deleted` from the selected mailbox (the folder-like message container currently open).
/// `LOGOUT` ends the session with the server, rather than merely closing a folder view.
///
/// * `2` `EXPUNGE` reports removal of current position `2`; higher positions shift down.
/// That number is not a `UID`. * `BYE` is an untagged notice that the session is ending;
/// its words explain why. A tagged `OK` completes its matching command. Void is the
/// Swift return type for no payload, not a word sent to the server. The existing notes
/// below explain the shared handler's limitations with these otherwise valid replies.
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
/// Each exchange is independent; text and identifiers vary by server.
///
/// Plain English: Release the selected mailbox without expunging messages marked Deleted;
/// there are no arguments.
/// Result: Void; no mailbox or message object is decoded.
///
/// Plain English: Permanently remove Deleted messages from the selected mailbox; there are no
/// arguments.
/// Protocol meaning: message `2` was removed. Current handler: the untagged message
/// response is unexpected, so the client can report failure after the removal occurred.
///
/// Plain English: End the server session; there are no arguments and this is not just leaving
/// a mailbox view.
/// The shared conditional-status handling can resolve on `BYE` before the tagged `OK`.
/// It does not return the `BYE` text or wait for channel shutdown as a result value.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
