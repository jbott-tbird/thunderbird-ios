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
/// // after connecting and authenticating to a server advertising NAMESPACE.
/// // Ask for mailbox namespace prefixes and hierarchy delimiters.
///
/// // Representative IMAP exchange; execute chooses the actual tag.
/// // C: A001 NAMESPACE
/// // S: * NAMESPACE (("" "/")) NIL NIL
/// // S: A001 OK NAMESPACE completed
///
/// let command = NamespaceCommand()
///
/// // Send the command and wait for completion; failures throw.
/// let namespaces = try await execute(command: command)
/// print(namespaces)
/// // The result describes the personal namespace with an empty prefix and / delimiter.
/// // This discovers naming conventions; it does not select a mailbox.
/// ```
///
/// Implementation example: `execute(command:)` is private to `IMAPClient.swift`; the command type is
/// internal. Constructing a command or calling `tagged(_:)` alone sends nothing. The executor installs
/// its handler, assigns a tag, writes the command, and awaits the typed result. `C:` and `S:` in the
/// comments label direction; they are not wire bytes. Replies and tags are illustrative. Public call
/// site: `let namespaces = try await client.namespace()`.
///
/// ## Purpose
///
/// Discovers personal, shared, and other-user mailbox namespaces.
///
/// ## Overview
///
/// Use this to discover the prefixes for personal folders, shared mailboxes, and other
/// users' mailboxes rather than assuming every server uses the same root hierarchy.
/// Each description supplies a prefix and an optional hierarchy delimiter.
///
/// ## Protocol context
///
/// RFC 2342 defines three namespace groups in one `NAMESPACE` response; a group can be
/// `NIL` when unavailable. NamespaceHandler flattens these groups into Namespace values
/// while preserving their Scope. No mailbox enumeration or message data is returned.
///
/// See [RFC 2342, section 5](https://www.rfc-editor.org/rfc/rfc2342.html#section-5).

struct NamespaceCommand: IMAPCommand {

    // MARK: IMAPCommand
    /// The value delivered when the command completes successfully.

    typealias Result = [Namespace]

    /// The response handler that produces this command's result.

    typealias Handler = NamespaceHandler

    /// The readable command name used in logs and error descriptions.

    var name: String { "namespace" }

    /// Creates the wire command with the supplied client tag.
    ///
    /// - Parameter tag: The identifier used to associate the server completion with this command.
    /// - Returns: The NIOIMAP command ready for encoding and transmission.

    func tagged(_ tag: String) -> NIOIMAPCore.TaggedCommand {
        TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .namespace)
    }
}

/// - Warning: This class is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// // Inside the IMAP module, with an existing connected NIO channel:
/// let promise = channel.eventLoop.makePromise(of: NamespaceHandler.Result.self)
/// let handler = NamespaceHandler(tag: "A001", promise: promise)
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
/// Flattens namespace responses into a collection retaining each namespace scope.
///
/// ## Overview
///
/// Use this to convert the three NIOIMAP namespace groups into one filterable array.
/// Personal descriptions are appended first, then shared descriptions, then other-user
/// descriptions; each gets its source Scope so consumers can distinguish mailbox roots.
/// The prefix is decoded from bytes and the optional server delimiter is preserved.
///
/// ## Protocol context
///
/// RFC 2342 groups these descriptions by access scope rather than by mailbox contents.
/// The result is delivered at tagged `OK`; `NO` or `BAD` fails it. This collector does not
/// list the actual mailboxes below each prefix.
///
/// Mutable response state is intended to be used on the channel event loop.

class NamespaceHandler: IMAPCommandHandler, @unchecked Sendable {

    // MARK: IMAPCommandHandler
    /// The decoded inbound value accepted by this handler.

    typealias InboundIn = Response

    /// The inbound value forwarded to the next handler.

    typealias InboundOut = Response

    /// The value delivered when the command completes successfully.

    typealias Result = [Namespace]

    /// The flattened namespace descriptions collected from the response.

    var namespaces: [Namespace] = []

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
                promise.succeed(namespaces)
            }
        case .untagged(let payload):
            switch payload {
            case .mailboxData(.namespace(let response)):
                // Map scoped NIO namespace descriptions into single, filterable collection
                for description in response.userNamespace {
                    namespaces.append(Namespace(.user, description: description))
                }
                for description in response.sharedNamespace {
                    namespaces.append(Namespace(.shared, description: description))
                }
                for description in response.otherUserNamespace {
                    namespaces.append(Namespace(.other, description: description))
                }
            default:
                break
            }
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
/// let description = NamespaceDescription(
///     string: ByteBuffer(string: "Shared/"),
///     char: "/",
///     responseExtensions: [:]
/// )
/// let namespace = Namespace(.shared, description: description)
/// ```
///
/// Only in NamespaceCommand.swift, where this private initializer is visible. The bridge preserves the
/// supplied scope, prefix, and delimiter; it does not discover namespaces itself.
///
/// ## Purpose
///
/// Bridges NIO namespace descriptions while retaining their response scope.
///
/// ## Overview
///
/// Use this bridge when a namespace response supplies a description separately from
/// its group. The caller supplies Scope, while this initializer copies the server's
/// prefix and delimiter without substituting the local default delimiter for nil.
/// That distinction preserves flat namespaces described by RFC 2342.

private extension Namespace {
    /// Creates the `NAMESPACE` command.
    ///
    /// - Parameters:
    ///
    /// Creates a namespace from the server description.
    ///
    /// - Parameters:
    ///   - scope: The personal, shared, or other-user response group.
    ///   - description: The server-supplied prefix and optional hierarchy delimiter.

    init(_ scope: Scope, description: NamespaceDescription) {
        self.init(scope, delimiter: description.delimiter, prefix: description.prefix)
    }
}

/// - Warning: This extension is not public. It groups IMAP implementation helpers whose default access is limited to this Swift source file.
///
/// ## Swift usage
///
/// ```swift
/// func decodedPrefix(of description: NamespaceDescription) -> String {
///     description.prefix
/// }
/// ```
///
/// Only in NamespaceCommand.swift. Given a description from the namespace decoder, read its prefix as a
/// Swift string.
///
/// ## Purpose
///
/// Decodes a namespace prefix from its NIO byte buffer.
///
/// ## Overview
///
/// Use this at the boundary between NIO byte buffers and the domain namespace model.
/// The readable prefix bytes become a Swift string; invalid UTF-8 sequences are replaced.
/// The helper does not remove delimiters, normalize paths, or enumerate mailboxes.
///
/// ## Protocol context
///
/// RFC 2342 describes the prefix as the name segment used to address that namespace.

private extension NamespaceDescription {
    /// The UTF-8 namespace prefix decoded from the server response.

    var prefix: String { String(decoding: string.readableBytesView, as: UTF8.self) }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Commands-NamespaceCommand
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
/// C: A001 NAMESPACE
/// S: * NAMESPACE (("" "/")) NIL (("Shared/" "/"))
/// S: A001 OK NAMESPACE completed
/// ```
///
///
/// ### Reading the syntax
///
/// `NAMESPACE` has no arguments. It asks for the roots under which mailbox names are
/// organized, not the actual folders or messages. A mailbox is the server container
/// usually shown as a folder. The reply has three groups in fixed order: personal,
/// other users, and shared. Parentheses group descriptions within each category.
///
/// ((`""` `"/"`)) describes one personal root: empty prefix `""` and separator /.
/// The middle `NIL` means no other-user namespace was returned, not a literal folder
/// named `NIL`. ((`"Shared/"` `"/"`)) describes a shared root whose names begin Shared/;
/// Shared/Team would name Team under that prefix. Quotes delimit strings. A delimiter
/// `NIL` inside a description means no hierarchy separator, unlike an absent whole group.
/// The final tagged `OK` confirms discovery completed; it does not select a mailbox.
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
/// Plain English: Discover personal, other-user, and shared name roots; there are no command
/// arguments.
///
/// Result: a .user namespace with empty prefix and / delimiter, followed by a .shared
/// namespace with prefix Shared/ and / delimiter. The middle `NIL` means no other-user
/// namespace; it does not create an empty Namespace entry. A `NIL` delimiter inside a
/// description means a flat namespace and becomes delimiter nil.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
