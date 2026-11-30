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
/// // Read counts without changing the selected mailbox.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 STATUS "INBOX" (MESSAGES RECENT UNSEEN)
/// // S: * STATUS "INBOX" (MESSAGES 8 RECENT 0 UNSEEN 2)
/// // S: A001 OK STATUS completed
///
/// let command = StatusCommand(MailboxName("INBOX"))
///
/// // Send the command and wait for completion; failures throw.
/// let status = try await execute(command: command)
/// print(status.unseenCount as Any)
/// // For these replies, unseenCount is 2; unrequested fields remain nil.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `let status = try await client.status(mailbox: MailboxName("INBOX"))`. The public method also
/// requests supported extension metadata.
///
/// ## Purpose
///
/// Requests mailbox counters and metadata without selecting the mailbox.
///
/// ## Overview
///
/// Use this to refresh badge counts or synchronization metadata for a mailbox without
/// changing the current selection. Requested attributes determine which optional fields
/// are present; unavailable fields are not equivalent to zero.
///
/// ## Protocol context
///
/// RFC 3501 defines `STATUS` as named mailbox metadata, including the actual `UNSEEN` count.
/// This differs from `SELECT`'s `UNSEEN` response code, which identifies a sequence number.
/// StatusHandler returns the parsed status object. The attribute helpers add selected
/// extension metadata according to the client's capability-mapping policy.
///
/// See [RFC 3501, section 6.3.10](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.10).

struct StatusCommand: IMAPCommand {
    /// The mailbox name sent as a command argument.

    let mailboxName: MailboxName

    /// The message or mailbox attributes requested by the command.

    let attributes: [MailboxAttribute]

    /// Creates the `STATUS` command.
    ///
    /// - Parameters:
    ///   - mailboxName: The mailbox name sent to the server.
    ///   - attributes: The attributes to request for each message or mailbox.

    init(_ mailboxName: MailboxName, attributes: [MailboxAttribute] = .standard) {
        self.mailboxName = mailboxName
        self.attributes = attributes
    }

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = MailboxStatus

    /// The response handler that produces this command's result.

    typealias Handler = StatusHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "status \"\(mailboxName)\"" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .status(mailboxName, attributes))
    }
}

/// - Warning: This class is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside the IMAP module, with an existing connected NIO channel:
/// let promise = channel.eventLoop.makePromise(of: StatusHandler.Result.self)
/// let handler = StatusHandler(tag: "A001", promise: promise)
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
/// Collects the mailbox metadata returned by `STATUS`.
///
/// ## Overview
///
/// Use this when an explicit `STATUS` command returns a parsed mailbox status object.
/// A `STATUS` payload replaces the pending result, and tagged `OK` delivers that result.
/// Unrequested fields remain optional rather than being synthesized as zero.
///
/// ## Protocol context
///
/// RFC 3501 defines `STATUS` data as a mailbox name plus requested attribute/value pairs.
/// The handler currently accepts the status payload without validating its mailbox name
/// against the requested mailbox, and completion tags are not checked here. Coordinate
/// command execution accordingly rather than assuming this collector demultiplexes replies.
///
/// Mutable response state is intended to be used on the channel event loop.

class StatusHandler: IMAPCommandHandler, @unchecked Sendable {
    /// - Warning: This property is not public. It is part of the internal implementation of the IMAP module and can be used only within that module. Its setter is private, so its value can be changed only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The mailbox status fields collected from server responses.

    private(set) var status: MailboxStatus = MailboxStatus()

    // MARK: IMAPCommandHandler
    /// The decoded inbound value accepted by this handler.

    typealias InboundIn = Response

    /// The inbound value forwarded to the next handler.

    typealias InboundOut = Response

    /// The value delivered when the command completes successfully.

    typealias Result = MailboxStatus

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
            switch payload {
            case .mailboxData(.status(_, let status)):
                self.status = status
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
/// let capabilities: Set<Capability> = [.objectID, .condStore]
/// let attributes: [MailboxAttribute] = .standard + .extended(capabilities)
/// let command = StatusCommand(MailboxName("INBOX"), attributes: attributes)
/// ```
///
/// Inside the IMAP module, add recognized extension attributes to the standard counters before
/// constructing STATUS. The set must reflect features advertised by the actual server.
///
/// ## Purpose
///
/// Chooses `STATUS` attributes from the feature tokens advertised by the server.
///
/// ## Overview
///
/// Use these helpers to add feature-dependent metadata to the default count request.
/// `OBJECTID` supplies a stable mailbox ID; `CONDSTORE` supplies a modification marker;
/// `APPENDLIMIT` supplies an upload-size limit; `STATUS=SIZE` supplies total mailbox bytes.
/// These values serve cache reuse, synchronization, and upload planning rather than
/// message body retrieval.
///
/// RFCs 8474, 7162, 7889, and 8438 define those respective extensions. This implementation
/// also adds baseline `UIDNEXT`/`UIDVALIDITY` when `UIDPLUS` is present as a local policy;
/// `UIDPLUS` is not a protocol prerequisite for those two baseline attributes.
///
/// Extension attributes are defined by [RFC 8474](https://www.rfc-editor.org/rfc/rfc8474.html),
/// [RFC 7889](https://www.rfc-editor.org/rfc/rfc7889.html), [RFC
/// 7162](https://www.rfc-editor.org/rfc/rfc7162.html),
/// and [RFC 8438](https://www.rfc-editor.org/rfc/rfc8438.html).

extension [MailboxAttribute] {
    /// Collects unique extension attributes enabled by the supplied capabilities.
    ///
    /// - Parameter capabilities: The server feature set.
    /// - Returns: Deduplicated attributes in unspecified order.

    static func extended(_ capabilities: Set<Capability>) -> Self {
        Array(Set(capabilities.flatMap { extended($0) }))
    }

    /// Maps a recognized capability to the `STATUS` attributes requested by this client.
    ///
    /// - Parameter capability: One advertised feature token.
    /// - Returns: The corresponding attributes, or an empty array when no mapping exists.
    ///
    /// This mapping is a client policy; `UIDNEXT` and `UIDVALIDITY` are baseline IMAP attributes,
    /// although this client adds them here when `UIDPLUS` is advertised.

    static func extended(_ capability: Capability) -> Self {
        switch capability {
        case .objectID: [.mailboxID]
        case .uidPlus: [.uidNext, .uidValidity]
        case .mailboxSpecificAppendLimit: [.appendLimit]
        case .condStore: [.highestModificationSequence]
        case .status(.size): [.size]
        default: []
        }
    }

    /// The baseline message, recent, and unseen counters requested by `STATUS`.

    static var standard: Self {
        [
            .messageCount,
            .recentCount,
            .unseenCount
        ]
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-StatusCommand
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
/// C: A001 STATUS "INBOX" (MESSAGES RECENT UNSEEN)
/// S: * STATUS "INBOX" (MESSAGES 8 RECENT 1 UNSEEN 2)
/// S: A001 OK STATUS completed
/// ```
///
///
/// ### Reading the syntax
///
/// `STATUS` names a mailbox explicitly and asks for metadata without changing the selected
/// working mailbox. `"INBOX"` is the incoming-mail container, usually displayed as a folder;
/// quotes delimit one name. (`MESSAGES` `RECENT` `UNSEEN`) is the requested field list.
///
/// `MESSAGES` `8` means eight messages total; `RECENT` `1` means one protocol-recent arrival;
/// `UNSEEN` `2` means two unread messages. Here `UNSEEN` is a count, unlike `SELECT`'s [`UNSEEN` n]
/// code, which names a position. The * `STATUS` response repeats the mailbox name so the
/// counts can be associated with it. `HIGHESTMODSEQ` `900` is an extension version marker
/// for metadata changes, not message position `900` or `UID` `900`.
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
/// Plain English: Read INBOX's total, protocol-recent, and unread counts without changing the
/// working mailbox.
///
/// Result: messageCount `8`, recentCount `1`, unseenCount `2`; other unrequested fields are nil.
/// The mailbox stays unselected, or the previous selection stays in effect.
///
/// With `CONDSTORE` support, an extended response can include `HIGHESTMODSEQ` `900`.
/// The parser stores this as modification metadata; it is not a message `UID` or date.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
