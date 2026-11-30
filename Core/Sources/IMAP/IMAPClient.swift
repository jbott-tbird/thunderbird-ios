// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import Foundation
import MIME
import NIO
import NIOIMAP
import NIOSSL
import OSLog

/// ## Swift usage
///
/// ```swift
/// let server = Server(
///     authentication: .plain("demo", password: "fictional-password"),
///     hostname: "imap.example.test"
/// )
/// let client = IMAPClient(server)
/// try await client.connect()
/// try await client.authenticate()
/// let status = try await client.select(mailbox: MailboxName("INBOX"))
/// let messages = try await client.fetch(attributes: [.uid, .flags])
/// try client.disconnect()
/// ```
///
/// An async throwing usage sketch with a fictional endpoint and credentials. connect does not
/// authenticate automatically. Production code should arrange disconnection on error paths as well as
/// success, and coordinate operations on this mutable client.
///
/// ## Purpose
///
/// Connects to one IMAP server and exposes asynchronous mailbox and message operations.
///
/// ## Overview
///
/// Use one client for one configured endpoint, then connect, authenticate, list or select
/// a mailbox, and fetch messages or consume change events. connect refreshes capabilities
/// but does not authenticate automatically. Commands use temporary typed collectors;
/// `IDLE` uses a long-running handler that yields an asynchronous event stream.
///
/// ## Protocol context
///
/// RFC 3501 describes connection/authentication/selection states and separates mailbox
/// metadata from fetched message attributes. Optional extensions add namespaces, stable
/// object IDs, previews, or pushed changes; the cached capability set guides some of those
/// choices. This class is the orchestration layer rather than the wire parser, and its
/// handlers do not provide complete tag-based demultiplexing for concurrent requests.
///
/// Companion examples show how server responses become capabilities, mailbox status,
/// partial messages, and change events. They also distinguish valid protocol behavior
/// from current collector limitations; an operation failure does not always establish
/// that the server made no changes.
///
/// Commands are encoded by NIOIMAP and decoded by command-specific handlers.
/// The bootstrap uses a plaintext pipeline for `.none` and implicit TLS for `.tls` and `.startTLS`.
///
/// See [SwiftNIO IMAP](https://github.com/apple/swift-nio-imap) for the underlying protocol API.

public class IMAPClient {
    /// The endpoint and default credentials used by this client.

    public let server: Server

    /// - Warning: This property is public to read, but its setter is private. Its value can be changed only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The cached capability tokens from discovery and authentication.

    public private(set) var capabilities: Set<Capability> = []

    /// Whether the stored NIO channel is currently active.

    public var isConnected: Bool { channel != nil && channel!.isActive }

    /// Whether an idle handler is installed locally.

    public var isIdling: Bool { idleHandler != nil }

    /// Requires a feature to be present in the cached server capabilities.
    ///
    /// - Parameter capability: The exact capability token to check.
    /// - Throws: ``IMAPError/capabilityNotSupported(_:)-enum.case`` when the token is absent.

    public func isSupported(_ capability: Capability) throws {
        guard capabilities.contains(capability) else {
            throw IMAPError.capabilityNotSupported(capability)
        }
    }

    /// Connects to the configured server over TLS and refreshes the capability cache.
    ///
    /// - Throws: ``IMAPError/alreadyConnected`` if a channel remains active, or an IMAP error for connection or capability discovery failure.

    public func connect() async throws {
        logger?.info("Connecting to \(self.server)…")
        resetInactiveChannel()
        guard channel == nil else {
            logger?.error("\(IMAPError.alreadyConnected)")
            throw IMAPError.alreadyConnected
        }
        do {
            self.channel =
                try await ClientBootstrap
                .bootstrap(server: server, logger: logger, group: group)
                .connect(host: server.hostname, port: server.port)
                .get()
            logger?.info("Connected to \(self.server)")
            try await refreshCapabilities()
        } catch {
            logger?.error("\(error)")
            throw IMAPError(error)
        }
    }

    /// Requests channel closure and clears the local connection reference.
    ///
    /// Channel closure is requested asynchronously; this method does not wait for it to complete.
    ///
    /// - Throws: ``IMAPError/notConnected`` if no channel is stored.

    public func disconnect() throws {
        guard let channel else {
            logger?.error("\(IMAPError.notConnected)")
            throw IMAPError.notConnected
        }
        channel.close(promise: nil)
        self.channel = nil
    }

    /// Authenticates with the connected IMAP ``Server``.
    ///
    /// - Parameter authentication: Credentials to use. Pass `nil` to use the server configuration.
    ///
    /// - Throws: ``IMAPError/authenticationFailed(_:failure:)`` when the server rejects an `OAUTHBEARER` or `XOAUTH2`
    ///   token, typically because it has expired. The rejection arrives as soon as the server sends it; `failure`
    ///   carries the server's reason when it gave one.
    /// - Throws: ``IMAPError/authenticationCredentialNotFound`` when no ``Authentication`` is provided or configured.
    /// - Throws: ``IMAPError/capabilityNotSupported(_:)`` when the server doesn't advertise the OAuth mechanism.
    /// - Throws: ``IMAPError/commandFailed(_:)`` for every other failure, including a timeout.
    /// - Note: `PLAIN` credentials that `AUTHENTICATE` rejects are tried again with `LOGIN`, so a wrong password
    ///   surfaces as the `LOGIN` command failing and not as `authenticationFailed`.

    public func authenticate(_ authentication: Authentication? = nil) async throws {
        guard let authentication: Authentication = authentication ?? server.authentication else {
            throw IMAPError.authenticationCredentialNotFound
        }
        logger?.info("Authenticating \(authentication)…")
        switch authentication {
        case .oauthbearer:
            try isSupported(.authenticate(.oauthBearer))
            let capabilities: [Capability] = try await execute(command: AuthenticateCommand(authentication))
            merge(capabilities: capabilities)
        case .xoauth2:
            try isSupported(.authenticate(.xoauth2))
            let capabilities: [Capability] = try await execute(command: AuthenticateCommand(authentication))
            merge(capabilities: capabilities)
        case .plain(let user, let password):
            do {
                try isSupported(.saslIR)
                let capabilities: [Capability] = try await execute(command: AuthenticateCommand(authentication))
                merge(capabilities: capabilities)
            } catch {
                try await login(username: user, password: password)
            }
        }
    }

    /// Authenticates with the IMAP `LOGIN` command and merges returned capabilities.
    ///
    /// - Parameters:
    ///   - username: The account login name.
    ///   - password: The account password sent over the TLS connection.
    /// - Throws: An IMAP error if the connection or command fails.
    ///
    /// See [RFC 3501, section 6.2.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.2.3).

    public func login(username: String, password: String) async throws {
        logger?.info("Logging in \(username)…")
        let capabilities: [Capability] = try await execute(command: LoginCommand(username: username, password: password))
        merge(capabilities: capabilities)
    }

    /// Sends `LOGOUT` to end the authenticated IMAP session.
    ///
    /// This method does not clear the local channel reference. The protocol directs the
    /// server to close the connection after its logout responses.
    ///
    /// - Throws: An IMAP error if the command cannot complete.
    ///
    /// See [RFC 3501, section 6.1.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.1.3).

    public func logout() async throws {
        logger?.info("Logging out…")
        try await execute(command: VoidCommand(.logout))
    }

    /// Fetches namespace prefixes and hierarchy delimiters available to the user.
    ///
    /// - Returns: The personal, shared, and other-user namespaces reported by the server.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 2342](https://www.rfc-editor.org/rfc/rfc2342.html).

    public func namespace() async throws -> [Namespace] {
        logger?.info("Fetching namespace…")
        let namespace: [Namespace] = try await execute(command: NamespaceCommand())
        logger?.info("Namespaces: \(namespace)")
        return namespace
    }

    /// Starts `IDLE` and streams supported mailbox change notifications.
    ///
    /// - Returns: An asynchronous stream finished by `IDLE` completion or a server disconnect response.
    /// - Throws: An IMAP error if `IDLE` is unsupported, already started, or cannot be sent.
    ///
    /// See [RFC 2177, section 3](https://www.rfc-editor.org/rfc/rfc2177.html#section-3).

    @discardableResult public func idle() async throws -> AsyncStream<IdleEvent> {
        try isSupported(.idle)
        logger?.info("Idle start…")
        return try await idleStart()
    }

    /// Sends `DONE`, waits for `IDLE` completion, and removes the idle handler.
    ///
    /// Returns without sending anything if there is no idle handler.
    ///
    /// - Throws: An IMAP error if disconnected or the `IDLE` completion fails.
    ///
    /// See [RFC 2177, section 3](https://www.rfc-editor.org/rfc/rfc2177.html#section-3).

    public func done() async throws {
        logger?.info("Idle done…")
        try await idleDone()
    }

    /// Polls the server for mailbox changes while `IDLE` is inactive.
    ///
    /// - Returns: The supported mailbox events collected during `NOOP`.
    /// - Throws: An IMAP error if idling, disconnected, or the command fails.
    ///
    /// See [RFC 3501, section 6.1.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.1.2).

    public func noop() async throws -> [IdleEvent] {
        logger?.info("Noop…")
        guard !isIdling else {
            // NIOIMAP automatically keeps idle alive and streams idle events
            // Manual `noop` polling is blocked by NIOIMAP during idle
            throw IMAPError.commandNotSupported("Noop during idle")
        }
        return try await execute(command: NoopCommand())
    }

    /// Lists mailboxes with optional status information.
    ///
    /// - Parameter wildcard: The `LIST` pattern character; `*` includes every hierarchy level and `%` limits matching to one level.
    /// - Returns: Mailbox descriptions paired with `STATUS` data when supplied by a server with `LIST-STATUS`.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.3.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.8).

    public func list(wildcard: Character = .wildcard) async throws -> [(Mailbox, Mailbox.Status?)] {
        logger?.info("Listing mailboxes…")
        return try await execute(command: ListCommand(options: .standard.filtered(capabilities), wildcard: wildcard))
    }

    /// Selects a mailbox, requesting read/write access.
    ///
    /// - Parameter name: The mailbox name on the server.
    /// - Returns: The initial mailbox status fields collected from the server.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.3.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.1).

    @discardableResult public func select(mailbox name: MailboxName) async throws -> Mailbox.Status {
        logger?.info("Selecting mailbox \(name)…")
        return try await execute(command: SelectCommand(name))
    }

    /// Selects a mailbox in read-only mode.
    ///
    /// - Parameter name: The mailbox name on the server.
    /// - Returns: The initial mailbox status fields collected from the server.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.3.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.2).

    public func examine(mailbox name: MailboxName) async throws -> Mailbox.Status {
        logger?.info("Examining mailbox \(name)…")
        return try await execute(command: ExamineCommand(name))
    }

    /// Requests mailbox status without selecting it.
    ///
    /// - Parameter name: The mailbox name on the server.
    /// - Returns: Baseline counters and supported extension metadata returned by the server.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.3.10](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.10).

    public func status(mailbox name: MailboxName) async throws -> Mailbox.Status {
        logger?.info("Refreshing mailbox \(name) status…")
        return try await execute(command: StatusCommand(name, attributes: .standard + .extended(capabilities)))
    }

    /// Permanently removes messages flagged Deleted from the selected mailbox.
    ///
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.4.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.3).

    public func expunge() async throws {
        logger?.info("Expunging selected mailbox…")
        try await execute(command: VoidCommand(.expunge))
    }

    /// Leaves the selected mailbox without expunging deleted messages.
    ///
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3691](https://www.rfc-editor.org/rfc/rfc3691.html).

    public func unselect() async throws {
        logger?.info("Unselecting mailbox…")
        try await execute(command: VoidCommand(.unselect))
    }

    /// Creates a mailbox.
    ///
    /// - Parameter name: The mailbox name on the server.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.3.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.3).

    public func create(mailbox name: MailboxName) async throws {
        logger?.info("Creating \"\(name)\" mailbox…")
        try await execute(command: CreateCommand(name))
    }

    /// Renames a mailbox.
    ///
    /// - Parameters:
    ///   - name: The mailbox name on the server.
    ///   - targetName: The new mailbox name.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.3.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.5).

    public func rename(mailbox name: MailboxName, to targetName: MailboxName) async throws {
        logger?.info("Renaming \"\(name)\" mailbox to \"\(targetName)\"…")
        try await execute(command: RenameCommand(name, to: targetName))
    }

    /// Deletes a mailbox.
    ///
    /// - Parameter name: The mailbox name on the server.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.3.4](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.4).

    public func delete(mailbox name: MailboxName) async throws {
        logger?.info("Deleting \"\(name)\" mailbox…")
        try await execute(command: DeleteCommand(name))
    }

    /// Adds a mailbox name to the subscription list.
    ///
    /// - Parameter name: The mailbox name on the server.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.3.6](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.6).

    public func subscribe(mailbox name: MailboxName) async throws {
        logger?.info("Subscribing \"\(name)\" mailbox…")
        try await execute(command: SubscribeCommand(name))
    }

    /// Removes a mailbox name from the subscription list.
    ///
    /// - Parameter name: The mailbox name on the server.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.3.7](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.7).

    public func unsubscribe(mailbox name: MailboxName) async throws {
        logger?.info("Unsubscribing \"\(name)\" mailbox…")
        try await execute(command: UnsubscribeCommand(name))
    }

    /// Closes the selected mailbox, expunging deleted messages when it is writable.
    ///
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.4.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.2).

    public func close() async throws {
        logger?.info("Closing selected mailbox…")
        try await execute(command: VoidCommand(.close))
    }

    /// Fetches attributes for a set of message sequence numbers.
    ///
    /// The default preset requests headers and metadata without the full message body.
    ///
    /// - Parameters:
    ///   - set: The message positions to fetch; defaults to all messages.
    ///   - attributes: The fetch attributes; unsupported extension attributes are filtered out.
    /// - Returns: Messages keyed by their current sequence numbers.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.4.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.5).

    public func fetch(_ set: SequenceSet = .all, attributes: [FetchAttribute] = .header) async throws -> MessageSet {
        logger?.info("Fetching messages by mailbox sequence number…")
        return try await execute(command: FetchCommand(set, attributes: attributes.filtered(capabilities)))
    }

    /// Fetches one message by its current sequence number.
    ///
    /// The default preset requests the complete message.
    ///
    /// - Parameters:
    ///   - number: The message position in the selected mailbox.
    ///   - attributes: The fetch attributes; unsupported extension attributes are filtered out.
    /// - Returns: The matching message.
    /// - Throws: An IMAP error if the command fails or no matching message is returned.
    ///
    /// See [RFC 3501, section 6.4.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.5).

    public func fetch(_ number: SequenceNumber, attributes: [FetchAttribute] = .complete) async throws -> Message {
        logger?.info("Fetching message \(number)…")
        let messages: MessageSet = try await fetch(SequenceSet(number), attributes: attributes)
        guard let message: Message = messages.first?.value else {
            throw IMAPError.commandFailed("Message \(number) not found")
        }
        return message
    }

    /// Fetches attributes for a set of UIDs.
    ///
    /// The default preset requests headers and metadata without the full message body.
    ///
    /// - Parameters:
    ///   - set: The mailbox-scoped UIDs to fetch.
    ///   - attributes: The fetch attributes; unsupported extension attributes are filtered out.
    /// - Returns: Messages keyed by sequence number, even though the request uses UIDs.
    /// - Throws: An IMAP error if the command fails.
    ///
    /// See [RFC 3501, section 6.4.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.8).

    public func fetch(uid set: UIDSet, attributes: [FetchAttribute] = .header) async throws -> MessageSet {
        logger?.info("Fetching messages by UID…")
        return try await execute(command: UIDFetchCommand(set, attributes: attributes.filtered(capabilities)))
    }

    /// Fetches one message by its mailbox-scoped `UID`.
    ///
    /// The default preset requests the complete message.
    ///
    /// - Parameters:
    ///   - uid: The `UID` in the selected mailbox.
    ///   - attributes: The fetch attributes; unsupported extension attributes are filtered out.
    /// - Returns: The matching message.
    /// - Throws: An IMAP error if the command fails or no matching message is returned.
    ///
    /// See [RFC 3501, section 6.4.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.8).

    public func fetch(uid: UID, attributes: [FetchAttribute] = .complete) async throws -> Message {
        logger?.info("Fetching message UID \(uid)…")
        let messages: MessageSet = try await fetch(uid: UIDSet(uid), attributes: attributes)
        guard let message: Message = messages.first?.value else {
            throw IMAPError.commandFailed("Message UID \(uid) not found")
        }
        return message
    }

    /// Creates a client with a dedicated single-threaded event-loop group.
    ///
    /// - Parameters:
    ///   - server: The connection endpoint and optional credentials.
    ///   - logger: The log destination; `nil` disables logging.

    public init(
        _ server: Server,
        logger: Logger? = Logger(subsystem: "net.thunderbird", category: "IMAP")
    ) {
        group = MultiThreadedEventLoopGroup(numberOfThreads: 1)
        self.server = server
        self.logger = logger
    }

    /// - Warning: This method is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// Installs a response handler, sends a tagged command, and waits for its result.
    ///
    /// The handler is removed and timeout task cancelled on exit. Errors inside the
    /// execution block surface as command failures except for `authenticationFailed`, which is preserved.
    ///
    /// - Parameter command: The typed command defining the handler, timeout, and result.
    /// - Returns: The value produced by the command handler.
    /// - Throws: ``IMAPError/notConnected`` without an active channel, or a command failure if execution fails.

    private func execute<T: IMAPCommand>(command: T) async throws -> T.Result {
        let logger: Logger? = logger  // Copy logger instead of capturing
        logger?.debug("Executing \(command)…")
        guard let channel, channel.isActive else {
            logger?.error("\(IMAPError.notConnected)")
            throw IMAPError.notConnected
        }
        let promise: EventLoopPromise<T.Result> = channel.eventLoop.makePromise(of: T.Result.self)
        let tag: String = UUID().uuidString(1)  // Hold onto specific auto-generated tag
        let handler: T.Handler = command.handler(tag: tag, promise: promise)
        let seconds: Int64 = max(command.timeout, 1)
        let task: Scheduled = group.next().scheduleTask(in: .seconds(seconds)) {
            let error: IMAPError = .timedOut(seconds: seconds)
            logger?.error("\(error)")
            promise.fail(error)
        }
        defer {
            channel.pipeline.removeHandler(handler, promise: nil)
            task.cancel()
        }
        do {
            try await channel.pipeline.addHandler(handler).get()
            let message: IMAPClientHandler.Message = IMAPClientHandler.OutboundIn.part(.tagged(command.tagged(tag)))
            try await channel.writeAndFlush(message).get()
            let result: T.Result = try await promise.futureResult.get()
            logger?.debug("\(command.description.capitalized(.sentence)) succeeded")
            if let clientBug = handler.clientBug {
                logger?.debug("CLIENTBUG: \(clientBug)")
            }
            return result
        } catch {
            promise.fail(error)
            logger?.error("\(error)")
            // Reported as "command failed", except a rejected credential, which callers must be able to recognize
            throw IMAPError(error, executing: command)
        }
    }

    /// - Warning: This method is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// Installs the long-running `IDLE` handler and sends the start command.
    ///
    /// Returns after writing the command; it does not await a server continuation response.
    ///
    /// - Returns: The stream receiving decoded mailbox changes.
    /// - Throws: An IMAP error if already idling, disconnected, or sending the command fails.

    private func idleStart() async throws -> AsyncStream<IdleEvent> {
        let logger: Logger? = logger  // Copy logger instead of capturing
        logger?.debug("Executing idle start…")
        guard !isIdling else {
            throw IMAPError.commandFailed("Idle already started")
        }
        guard let channel, channel.isActive else {
            logger?.error("\(IMAPError.notConnected)")
            throw IMAPError.notConnected
        }
        var continuation: AsyncStream<IdleEvent>.Continuation?
        let idleEvents: AsyncStream<IdleEvent> = AsyncStream { continuation = $0 }
        let promise: EventLoopPromise<Void> = channel.eventLoop.makePromise(of: Void.self)
        let tag: String = UUID().uuidString(1)  // Hold onto specific auto-generated tag
        idleHandler = IdleHandler(tag: tag, promise: promise, continuation: continuation)
        let seconds: Int64 = .timeout
        let task: Scheduled = group.next().scheduleTask(in: .seconds(seconds)) {
            let error: IMAPError = .timedOut(seconds: seconds)
            logger?.error("\(error)")
            promise.fail(error)
        }
        defer { task.cancel() }
        do {
            try await channel.pipeline.addHandler(idleHandler!).get()
            let command: TaggedCommand = TaggedCommand(tag: Command.Tag(stringLiteral: tag), command: .idleStart)
            let message: IMAPClientHandler.Message = IMAPClientHandler.OutboundIn.part(.tagged(command))
            try await channel.writeAndFlush(message).get()
            return idleEvents
        } catch {
            promise.fail(error)
            logger?.error("\(error)")
            idleHandler = nil
            throw IMAPError.commandFailed("Idle start failed")
        }
    }

    /// - Warning: This method is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// Finishes an active `IDLE` command and removes its handler.
    ///
    /// - Throws: An IMAP error if disconnected or the completion promise fails.

    private func idleDone() async throws {
        guard let channel, channel.isActive else {
            logger?.error("\(IMAPError.notConnected)")
            throw IMAPError.notConnected
        }
        guard let idleHandler else { return }
        try? await channel.writeAndFlush(IMAPClientHandler.OutboundIn.part(.idleDone)).get()
        logger?.info("Idle done")
        defer {
            channel.pipeline.removeHandler(idleHandler, promise: nil)
            self.idleHandler = nil
        }
        try await idleHandler.promise.futureResult.get()
    }

    /// - Warning: This method is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// Replaces the cached capabilities with a new `CAPABILITY` result.
    ///
    /// - Throws: An IMAP error if capability discovery fails.

    private func refreshCapabilities() async throws {
        logger?.info("Refreshing capabilities…")
        capabilities = Set(try await execute(command: CapabilityCommand()))
        logger?.info("Capabilities: \(self.capabilities)")
    }

    /// - Warning: This method is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// Clears a retained channel when it is no longer active.

    private func resetInactiveChannel() {
        guard let channel, !channel.isActive else { return }
        self.channel = nil
        logger?.info("Channel reset; ready to connect")
    }

    /// - Warning: This method is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// Adds nonempty authentication capability results to the cache.
    ///
    /// - Parameter capabilities: The newly advertised tokens; an empty array leaves the cache unchanged.

    private func merge(capabilities: [Capability]) {
        guard !capabilities.isEmpty else { return }
        logger?.info("Merging capabilities…")
        for capability in capabilities {
            self.capabilities.insert(capability)
        }
        logger?.info("Capabilities: \(self.capabilities)")
    }

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The installed long-running `IDLE` response handler.

    private var idleHandler: IdleHandler?

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The retained connection channel, if one has been established.

    private var channel: Channel?

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// A reserved counter that is not currently used.

    private var count: Int = 0

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The dedicated event-loop group used for the connection and scheduled timeouts.

    private let group: EventLoopGroup

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The optional logging destination.

    private let logger: Logger?
}

/// ## Swift usage
///
/// ```swift
/// let wildcard = Character.wildcard
/// let defaultDelimiter = Character.delimiter
/// ```
///
/// Read local defaults for LIST and namespace construction. Use a server-reported delimiter when
/// available rather than assuming the fallback dot matches its hierarchy.
///
/// ## Purpose
///
/// Defines conventional mailbox pattern and hierarchy characters used by this module.
///
/// ## Overview
///
/// Use these characters as local defaults when constructing namespaces and `LIST` patterns.
/// The dot delimiter is a fallback convention, not a discovery result; actual `LIST` and
/// `NAMESPACE` responses can specify a different delimiter or none at all. The star wildcard
/// has protocol meaning for matching across hierarchy levels.
///
/// ## Protocol context
///
/// RFC 3501 defines `LIST` wildcard behavior and server-provided hierarchy separators.
/// The prefix character is reserved locally and is not how command tags are generated here.

extension Character {
    /// The default hierarchy delimiter used when constructing local namespace values.

    public static let delimiter: Self = "."

    /// The IMAP `LIST` wildcard matching every hierarchy level.

    public static let wildcard: Self = "*"

    /// - Warning: This property is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// A reserved command-prefix character.

    static let prefix: Self = "a"
}

/// - Warning: This extension is not public. It groups IMAP implementation helpers whose default access is limited to this Swift source file.
///
/// ## Swift usage
///
/// ```swift
/// // Inside IMAPClient.swift, with the existing client event-loop group:
/// let bootstrap = ClientBootstrap.bootstrap(
///     server: server,
///     logger: logger,
///     group: group
/// )
/// let channel = try await bootstrap.connect(host: server.hostname, port: server.port).get()
/// ```
///
/// This private helper is visible only in IMAPClient.swift. server, logger, and group are existing
/// client configuration/lifecycle values; the async throwing example must not create an unmanaged
/// second group. The factory selects the transport using the stored security mode.
///
/// ## Purpose
///
/// Builds the NIO transport pipeline with the IMAP codec and optional implicit TLS.
///
/// ## Overview
///
/// Use this factory when opening the socket so the transport and IMAP handlers are installed
/// before application commands are written. The server hostname is passed to TLS, and
/// the caller's event-loop group owns the connection. The optional byte logger is present
/// only as commented-out setup and is not currently part of the active pipeline.
///
/// SwiftNIO supplies the bootstrap/pipeline API; SwiftNIO SSL supplies the TLS handler.
/// The `.tls` and `.startTLS` modes use RFC 8314 implicit TLS. The `.none` mode sends plaintext.

private extension ClientBootstrap {
    /// Creates a bootstrap with TLS and IMAP handlers.
    ///
    /// TLS handler initialization errors propagate through the channel initializer.
    ///
    /// - Parameters:
    ///   - server: The endpoint whose hostname is used for TLS verification.
    ///   - logger: Reserved logging configuration; currently unused by the active pipeline.
    ///   - group: The event-loop group that owns the connection.
    /// - Returns: A configured NIO client bootstrap.

    static func bootstrap(
        server: Server,
        logger: Logger? = nil,
        group: EventLoopGroup
    ) -> Self {
        Self(group: group).channelInitializer { channel in
            channel.eventLoop.makeCompletedFuture {
                var handlers: [ChannelHandler] = [
                    // LoggingHandler(logger), // Enable byte-level logging
                    IMAPClientHandler(parserOptions: .max)
                ]
                // TLS is a handler like any other, and it has to come first so that it wraps everything the IMAP
                // handler reads and writes. Only add it when the server expects TLS: with `.none` the server speaks
                // plain text from the first byte, so a TLS handshake would get no answer and the connection would
                // never reach CAPABILITY. `.startTLS` gets the handler too, because STARTTLS isn't implemented here
                // yet and those servers are connected to with TLS from the start.
                if server.connectionSecurity != .none {
                    handlers.insert(try TLSClientHandler(serverHostname: server.hostname), at: 0)
                }
                try channel.pipeline.syncOperations.addHandlers(handlers)
            }
        }
    }
}

/// - Warning: This extension is not public. It groups IMAP implementation helpers whose default access is limited to this Swift source file.
///
/// ## Swift usage
///
/// ```swift
/// let context: NIOSSLContext = .ssl
/// ```
///
/// Only in IMAPClient.swift, obtain the default client TLS context. The helper uses a forced
/// initializer, so construction failure is not surfaced as a recoverable throw.
///
/// ## Purpose
///
/// Provides the default NIOSSL client context used by the implicit TLS pipeline.
///
/// ## Overview
///
/// Use this shared factory to obtain the default client TLS configuration for each
/// handler construction. NIOSSL sets the encryption and certificate-verification behavior;
/// this helper does not install custom trust roots or account-specific TLS options.
///
/// SwiftNIO SSL, rather than the IMAP command grammar, defines this context API.
/// The forced initializer means a configuration failure terminates rather than throwing
/// through connect's ordinary error path.

private extension NIOSSLContext {
    /// A default TLS client context; context creation failure terminates the process.

    static var ssl: Self { try! Self(configuration: .makeClientConfiguration()) }
}

/// - Warning: This function is private. It is part of the IMAP implementation and can be used only within this Swift source file.
///
/// Creates a TLS client handler with default certificate verification.
///
/// Handler creation throws if the supplied hostname is invalid.
/// See [SwiftNIO SSL](https://github.com/apple/swift-nio-ssl) for TLS configuration behavior.
///
/// - Parameter serverHostname: The hostname used for SNI and certificate hostname checks, when supplied.
/// - Returns: The TLS handler.

private func TLSClientHandler(serverHostname: String? = nil) throws -> NIOSSLClientHandler {
    try NIOSSLClientHandler(context: .ssl, serverHostname: serverHostname)
}

/// - Warning: This extension is not public. It groups IMAP implementation helpers whose default access is limited to this Swift source file.
///
/// ## Swift usage
///
/// ```swift
/// let options: ResponseParser.Options = .max
/// let handler = IMAPClientHandler(parserOptions: options)
/// ```
///
/// Only in IMAPClient.swift, pass the custom limits to the NIOIMAP handler. Constructing the handler
/// does not attach it to a channel or fetch a message.
///
/// ## Purpose
///
/// Configures large message parsing while preserving NIOIMAP's default literal limit.
///
/// ## Overview
///
/// Use these parser settings when messages can contain large MIME structures or bodies.
/// The buffer limit is 1 MiB, the attribute/body limits use their maximum values, and the
/// literal limit stays at NIOIMAP's default. These limits govern different parser resources;
/// a 1 MiB buffer setting is not a claim that every full message is limited to 1 MiB.
///
/// ## Protocol context
///
/// RFC 3501's literal syntax permits counted byte payloads. NIOIMAP controls how those
/// payloads are buffered and streamed; changing parser limits does not change what the
/// application's Message component decoder can retain.
///
/// The input buffer limit is 1 MiB; attribute and body-size limits use their maximum values.

private extension ResponseParser.Options {
    /// Parser limits with a 1 MiB buffer and the default IMAP literal limit.

    static var max: Self {
        Self(
            bufferLimit: 1024 * 1024,
            messageAttributeLimit: .max,
            bodySizeLimit: .max,
            literalSizeLimit: IMAPDefaults.literalSizeLimit
        )
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Client-IMAPClient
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
/// S: * CAPABILITY IMAP4rev1 IDLE OBJECTID
/// S: A001 OK CAPABILITY completed
/// ```
///
/// #### Example 2
///
/// ```imap
/// C: A002 STATUS "INBOX" (MESSAGES RECENT UNSEEN)
/// S: * STATUS "INBOX" (MESSAGES 8 RECENT 0 UNSEEN 2)
/// S: A002 OK STATUS completed
/// ```
///
/// #### Example 3
///
/// ```imap
/// C: A003 UID FETCH 101 (UID FLAGS)
/// S: * 2 FETCH (UID 101 FLAGS (\Seen))
/// S: A003 OK UID FETCH completed
/// ```
///
/// #### Example 4
///
/// ```imap
/// C: A004 IDLE
/// S: + idling
/// S: * 9 EXISTS
/// ```
///
/// #### Example 5
///
/// ```imap
/// C: DONE
/// S: A004 OK IDLE completed
/// ```
///
///
/// ### Reading the syntax
///
/// A mailbox is IMAP's server-side message container, normally shown as a folder.
/// `SELECT "INBOX"` (not repeated in these excerpts) would make INBOX the working mailbox;
/// `FETCH` and `IDLE` changes then refer to it. Quotes delimit names and permit spaces.
///
/// 1: CAPABILITY has no arguments; IMAP4rev1, IDLE, and OBJECTID advertise features.
/// 2: STATUS "INBOX" names a mailbox explicitly; (MESSAGES RECENT UNSEEN) asks for total,
/// protocol-recent-arrival, and unread counts. `8`, `0`, and `2` are the returned counts.
/// 3: UID FETCH 101 uses a mailbox identifier, not the 101st position. (UID FLAGS) asks
/// for identifier and state; * `2` `FETCH` reports current position `2`, `UID` `101`, and `\Seen`
/// (read). Positions can shift while UIDs stay stable within a mailbox/`UIDVALIDITY`.
/// 4: IDLE has no arguments. The + continuation means the server is ready for the
/// long-running wait; * `9` EXISTS announces nine messages. `DONE` has no tag because it
/// ends that pending `IDLE` exchange; the server's `A004` `OK` completes the original command.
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
/// Illustrative independent exchanges; `C:`/`S:` are direction labels, not wire bytes.
/// These show the parsed data flow, not complete session transcripts.
///
/// 1. Discover capabilities after connect
/// Plain English: Ask for supported feature tokens; this command has no arguments and selects
/// no folder.
/// capabilities becomes a set of three tokens; this is feature discovery, not login.
///
/// 2. Read counts without changing the working mailbox
/// Plain English: Read INBOX's total, protocol-recent, and unread counts without changing the
/// working mailbox.
/// status returns messageCount `8`, recentCount `0`, unseenCount `2`. Unrequested fields stay nil.
///
/// 3. Fetch by UID after selecting a mailbox
/// Plain English: Read the identifier and flags of `UID` `101` in the selected mailbox, not
/// position `101`.
/// The batch result key is sequence number `2`; Message.uid is `101`. No envelope/body was
/// supplied by this attribute set. The single-message overload returns the value or
/// throws when the batch is empty.
///
/// 4. Consume changes during IDLE
/// Plain English: Start waiting for server changes to the selected mailbox; there are no
/// arguments.
/// Plain English: End the already pending `IDLE` command; `DONE` is a continuation response with
/// no new command tag.
/// The stream yields status(messageCount: `9`), then finishes when `IDLE` completes.
/// A transport failure is not itself a typed IdleEvent with every error detail.
///
/// The TLS bootstrap currently ignores requested plaintext/`STARTTLS` modes. Some valid
/// unsolicited payloads are rejected by the shared void handler; execute then reports
/// a command failure even if the server has already changed mailbox state.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
