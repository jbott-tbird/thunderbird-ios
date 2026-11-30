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
/// // List all hierarchy levels; omit return options for this basic exchange.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 LIST "" "*"
/// // S: * LIST (\HasNoChildren) "/" "INBOX"
/// // S: A001 OK LIST completed
///
/// let command = ListCommand(options: [], wildcard: "*")
///
/// // Send the command and wait for completion; failures throw.
/// let mailboxes = try await execute(command: command)
/// for (mailbox, status) in mailboxes {
///     print(mailbox, status as Any)
/// }
/// // For this reply, one mailbox is returned; its optional status is nil.
/// // LIST discovers folders without selecting one for message operations.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `let mailboxes = try await client.list(wildcard: "*")`. The public method filters
/// subscription and status return options based on the server's advertised capabilities.
///
/// ## Purpose
///
/// Lists mailboxes and requests subscription information and message counts.
///
/// ## Overview
///
/// Use this to populate the folder list, inspect hierarchy attributes, and obtain
/// optional counters without issuing one `STATUS` command per mailbox. The empty reference
/// name and supplied wildcard determine which mailbox names match.
///
/// ## Protocol context
///
/// RFC 3501 defines `LIST` names, attributes, and hierarchy delimiters. RFC 5258 adds
/// return options such as `SUBSCRIBED`, and RFC 5819 adds accompanying `STATUS` data.
/// `SUBSCRIBED` adds subscription information for matching mailboxes. ListHandler pairs each
/// description with
/// status for the same mailbox name, leaving that tuple's status nil if absent.
///
/// See [RFC 3501, section 6.3.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.8).
/// Return options use [RFC 5258](https://www.rfc-editor.org/rfc/rfc5258.html) and [RFC
/// 5819](https://www.rfc-editor.org/rfc/rfc5819.html).

struct ListCommand: IMAPCommand {
    /// The return options included in the `LIST` request.

    let options: [ReturnOption]

    /// The `LIST` wildcard character; `*` matches all hierarchy levels.

    let wildcard: Character

    /// Creates the `LIST` command.
    ///
    /// - Parameters:
    ///   - options: `LIST` return options supported by the server.
    ///   - wildcard: The `LIST` pattern character, such as `*` for all hierarchy levels.

    init(options: [ReturnOption], wildcard: Character) {
        self.options = options
        self.wildcard = wildcard
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = [(MailboxInfo, MailboxStatus?)]

    /// The response handler that produces this command's result.

    typealias Handler = ListHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "list" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .list(nil, reference: .reference, .mailbox(wildcard), options))
    }
}

/// - Warning: This class is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside the IMAP module, with an existing connected NIO channel:
/// let promise = channel.eventLoop.makePromise(of: ListHandler.Result.self)
/// let handler = ListHandler(tag: "A001", promise: promise)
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
/// Combines `LIST` mailbox descriptions with optional `STATUS` responses by mailbox name.
///
/// ## Overview
///
/// Use this to join mailbox hierarchy descriptions and status responses that arrive
/// as separate untagged records. Descriptions remain in `LIST` arrival order; status is
/// looked up by the exact MailboxName when constructing the result tuples on tagged `OK`.
/// No matching status means nil, not zero messages.
///
/// ## Protocol context
///
/// RFC 5258 extends `LIST` attributes and RFC 5819 permits `STATUS` data alongside `LIST`.
/// This collector does not require status to arrive immediately after its mailbox
/// record. `NO` or `BAD` fails the promise, and other response kinds are forwarded unchanged.
///
/// Mutable response state is intended to be used on the channel event loop.

class ListHandler: IMAPCommandHandler, @unchecked Sendable {

    // MARK: IMAPCommandHandler
    /// The decoded inbound value accepted by this handler.

    typealias InboundIn = Response

    /// The inbound value forwarded to the next handler.

    typealias InboundOut = Response

    /// The value delivered when the command completes successfully.

    typealias Result = [(MailboxInfo, MailboxStatus?)]

    /// The mailbox descriptions collected from `LIST` responses.

    var mailboxes: [MailboxInfo] = []

    /// The mailbox status fields collected from server responses.

    var status: [MailboxName: MailboxStatus] = [:]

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
                promise.succeed(mailboxes.map { ($0, status[$0.path.name]) })
            }
        case .untagged(let payload):
            switch payload {
            case .mailboxData(.list(let mailbox)):
                mailboxes.append(mailbox)
            case .mailboxData(.status(let name, let status)):
                self.status[name] = status
            default:
                break
            }
        default:
            break
        }
        context.fireChannelRead(data)
    }
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let options: [ReturnOption] = .standard.filtered(capabilities)
/// ```
///
/// Pass the server's advertised capabilities before constructing a ListCommand.
///
/// ## Purpose
///
/// Choose subscription and status options supported by the server.

extension [ReturnOption] {

    /// Return subscription state and message counts with every listed mailbox.

    static let standard: Self = [
        .subscribed,
        .statusOption(.standard)
    ]

    // Filter unsupported return options according to server capabilities
    func filtered(_ capabilities: Set<Capability>) -> Self {
        guard capabilities.contains(.listExtended) else {
            return []  // Server only accepts `LIST` without a `RETURN` clause
        }
        return filter { option in
            switch option {
            case .statusOption: capabilities.contains(.listStatus)
            default: true
            }
        }
    }
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let reference: MailboxName = .reference
/// let command = ListCommand(options: [], wildcard: "*")
/// ```
///
/// Inside the IMAP module, the empty reference is used by ListCommand to evaluate its wildcard from the
/// server default root. Constructing it does not enumerate mailboxes.
///
/// ## Purpose
///
/// Provides an empty reference name for root-relative `LIST` patterns.
///
/// ## Overview
///
/// `LIST` combines a reference name with a mailbox pattern. Use the empty reference
/// when the pattern itself should start from the server's default namespace rather
/// than a previously selected folder's path. This value contains an empty byte buffer;
/// it is not a request for the INBOX mailbox.
///
/// ## Protocol context
///
/// RFC 3501 section 6.3.8 defines reference-name and pattern interpretation for `LIST`.

extension MailboxName {
    /// The empty mailbox reference used for root-relative `LIST` patterns.

    static var reference: Self { Self(ByteBuffer(string: "")) }
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let pattern = MailboxPatterns.mailbox("%")
/// ```
///
/// Inside the IMAP module, construct a single-level LIST wildcard pattern. The helper accepts one
/// character, not an arbitrary multi-character mailbox-name pattern.
///
/// ## Purpose
///
/// Builds a `LIST` mailbox pattern from a wildcard character.
///
/// ## Overview
///
/// Use this with the empty reference name to enumerate mailbox names at one or all
/// hierarchy levels. It encodes exactly the supplied character, not an arbitrary
/// multi-character folder pattern, and does not validate that the character is a wildcard.
///
/// ## Protocol context
///
/// RFC 3501 assigns * to matching across delimiters and % to matching within a level;
/// the actual delimiter is supplied by the server, not fixed by this helper.

extension MailboxPatterns {
    /// Creates a mailbox pattern containing one wildcard.
    ///
    /// - Parameter wildcard: `*` matches all levels; `%` matches within a hierarchy level.
    /// - Returns: The NIOIMAP mailbox pattern.
    ///
    /// See [RFC 3501, section 6.3.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.8).

    static func mailbox(_ wildcard: Character = .wildcard) -> Self {
        .mailbox(ByteBuffer(string: "\(wildcard)"))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-ListCommand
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
/// C: A001 LIST "" "*" RETURN (SUBSCRIBED STATUS (MESSAGES RECENT UNSEEN))
/// S: * LIST (\Subscribed \HasNoChildren) "/" "INBOX"
/// S: * STATUS "INBOX" (MESSAGES 8 RECENT 0 UNSEEN 2)
/// S: * LIST (\HasNoChildren) "/" "Archive"
/// S: A001 OK LIST completed
/// ```
///
///
/// ### Reading the syntax
///
/// `LIST` discovers mailbox names: IMAP mailboxes are the containers apps usually show
/// as folders. In `LIST` `""` `"*"`, `""` is an empty reference/root name and `"*"` is the pattern.
/// Within this pattern, * matches across hierarchy levels; % would match within one
/// level. This wildcard is different from the leading * on untagged server responses.
/// Quotes delimit names/patterns and allow spaces; the quotation marks are not name bytes.
///
/// `RETURN` (...) asks for extra information. `SUBSCRIBED` requests subscription attributes;
/// it does not restrict results to subscribed folders. `STATUS` (...) requests mailbox counts:
/// `MESSAGES` total, `RECENT` protocol-recent arrivals, `UNSEEN` unread. Nested parentheses
/// associate those fields with `STATUS` rather than with the top-level option list.
///
/// In * `LIST` (`\Subscribed` `\HasNoChildren`) `"/"` `"INBOX"`, attributes come first, then the
/// hierarchy delimiter /, then the name INBOX. `\Subscribed` is a folder subscription marker;
/// `\HasNoChildren` says it has no child folders. `\Noselect` would mark a hierarchy node
/// that cannot be opened for messages. These are mailbox attributes, not message flags.
/// With delimiter /, Work/Projects represents Projects under Work; other servers may
/// use a dot or `NIL` for no hierarchy. * `STATUS` carries counts for the named mailbox.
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
/// Plain English: List names across the hierarchy from the empty reference, with subscription
/// markers and mailbox counts. This example assumes the server advertises both `LIST-EXTENDED`
/// and `LIST-STATUS`. Without `LIST-EXTENDED`, the client sends a plain `LIST`. With only
/// `LIST-EXTENDED`, it requests subscription attributes.
///
/// Result: two tuples. INBOX has an associated MailboxStatus; Archive's status is nil
/// in this illustrative response. The / character is the server hierarchy delimiter.
/// `RETURN` (`SUBSCRIBED`) adds attributes; Archive need not be subscribed to appear.
/// A nonselectable hierarchy container may carry `\Noselect` rather than message counts.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
