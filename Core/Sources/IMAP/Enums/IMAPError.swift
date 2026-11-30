// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import MIME
import NIOIMAPCore

/// ## Swift usage
///
/// ```swift
/// let error = IMAPError.notConnected
/// let explanation = error.description
/// ```
///
/// Use the case to identify a missing connection and its description for diagnostics. The client may
/// wrap command-handler errors, so do not assume every underlying failure reaches the caller as its
/// original case.
///
/// ## Purpose
///
/// Connection, authentication, capability, and command failures exposed by the IMAP module.
///
/// ## Overview
///
/// Use this to distinguish local precondition failures, unsupported features, command
/// failures, and errors originating in lower networking layers. Convenience constructors
/// attach a capability name, command description, or server response text to the case.
/// Equality currently compares rendered descriptions, not underlying error identities.
///
/// ## Protocol context
///
/// RFC 3501 defines `NO` and `BAD` completions and response text; RFC 5530 adds machine-readable
/// response codes. This enum is an application error vocabulary, not a one-to-one model
/// of all those codes. IMAPClient.execute currently turns handler/timeout errors inside
/// its execution block into a commandFailed description, which can hide the original case.
///
/// See [RFC 3501, section 7.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-7.1)
/// and [RFC 5530](https://www.rfc-editor.org/rfc/rfc5530.html).

public enum IMAPError: Error, CustomStringConvertible, Equatable {
    /// A connection already exists when a new connection is requested.

    case alreadyConnected

    /// No explicit or configured authentication credentials are available.

    case authenticationCredentialNotFound

    /// Authentication response encoding failed, with explanatory text.

    case authenticationEncodingFailed(_ description: String)

    /// The server rejected the credential sent with `AUTHENTICATE`, ending the command with a tagged `NO`.
    ///
    /// Unlike a timeout or a dropped connection, retrying the same command can't fix this: the credential itself
    /// has to change. For OAuth that means refreshing the access token or signing in again. ``IMAPClient``
    /// therefore reports it as its own case, where every other failed command becomes ``commandFailed(_:)``.
    ///
    /// - Parameters:
    ///   - description: The human-readable text of the server's `NO` response, such as `SASL authentication failed`.
    ///   - failure: The error result the server sent in a challenge before the `NO`; `nil` when it sent none or
    ///     sent something that isn't an OAuth error result. `PLAIN` never has one.

    case authenticationFailed(_ description: String, failure: AuthenticationFailure? = nil)

    /// A required capability was not advertised by the server.

    case capabilityNotSupported(_ description: String)

    /// A command failed, with explanatory text.

    case commandFailed(_ description: String)

    /// The requested command is unsupported by this client or server.

    case commandNotSupported(_ description: String)

    /// The operation requires an active connection.

    case notConnected

    /// The server disconnected from the session.

    case serverDisconnected

    /// The operation exceeded the associated timeout in seconds.

    case timedOut(seconds: Int64)

    /// An error from NIO or another underlying layer.

    case underlying(_ error: Error)  // Wrap NIO errors

    /// The server returned a response the handler did not expect.

    case unexpectedResponse(_ description: String)

    /// - Warning: This initializer is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Preserves an IMAP error or wraps an error from another layer.
    ///
    /// - Parameter error: The original transport, parser, or application error.

    init(_ error: Error) {
        self = error as? Self ?? .underlying(error)
    }

    /// - Warning: This initializer is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Map the error that ended a command to the error ``IMAPClient`` throws for it.
    ///
    /// Almost every failure is flattened into ``commandFailed(_:)`` naming the command, because callers act on
    /// "this command didn't work" and not on the transport detail behind it. The exception is
    /// ``authenticationFailed(_:failure:)``, which passes through untouched: flattening it would hide the one
    /// fact the account layer needs in order to refresh an expired token instead of retrying or giving up.
    ///
    /// - Parameters:
    ///   - error: The error the command's promise failed with, or the error thrown while writing the command.
    ///   - command: The command that was being executed.

    init(_ error: Error, executing command: any IMAPCommand) {
        if let error: Self = error as? Self, case .authenticationFailed = error {
            self = error
        } else {
            self = .commandFailed(command.description)
        }
    }

    /// - Warning: This method is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Creates an error for an unadvertised feature.
    ///
    /// - Parameter capability: The required capability token.
    /// - Returns: An error containing its textual representation.

    static func capabilityNotSupported(_ capability: Capability) -> Self {
        .capabilityNotSupported("\(capability)")
    }

    /// - Warning: This method is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Creates an error identifying a failed command.
    ///
    /// - Parameter command: The command that failed.
    /// - Returns: An error containing a readable command description.

    static func commandFailed(_ command: any IMAPCommand) -> Self {
        .commandFailed("\(command) failed")
    }

    /// - Warning: This method is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Creates an error identifying an unsupported command.
    ///
    /// - Parameter command: The command the client cannot execute.
    /// - Returns: An error containing the command description.

    static func commandNotSupported(_ command: any IMAPCommand) -> Self {
        .commandNotSupported(command.description)
    }

    /// - Warning: This method is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Creates an error from server response text.
    ///
    /// - Parameter text: The unexpected server response.
    /// - Returns: An error containing the human-readable server text.

    static func unexpectedResponse(_ text: ResponseText) -> Self {
        .unexpectedResponse(text.text)
    }

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String {
        switch self {
        case .alreadyConnected: "Already connected"
        case .authenticationCredentialNotFound: "Authentication credential not found"
        case .authenticationEncodingFailed(let description): "Authentication failed SASL encoding: \(description)"
        case .authenticationFailed(let description, let failure):
            // Lead with the server's own words; append the decoded error result when there is one
            "Authentication failed: \(description)" + (failure.map { " (\($0))" } ?? "")
        case .capabilityNotSupported(let description), .commandNotSupported(let description): "\(description.capitalized(.sentence)) not supported"
        case .commandFailed(let description): "\(description.capitalized(.sentence))"
        case .notConnected: "Not connected"
        case .serverDisconnected: "Server disconnected"
        case .timedOut(let seconds): "Timed out after \(seconds) \(seconds == 1 ? "second" : "seconds")"
        case .underlying(let error): "Underlying error: \(error.localizedDescription)"
        case .unexpectedResponse(let description): "Unexpected response: \(description)"
        }
    }

    // MARK: Equatable
    /// Compares the rendered descriptions of two errors.
    ///
    /// - Parameters:
    ///   - lhs: The first error.
    ///   - rhs: The second error.
    /// - Returns: Whether their descriptions match, regardless of underlying error identity.

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.description == rhs.description
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Enums-IMAPError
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
/// S: A001 NO Permission denied
/// ```
///
///
/// ### Reading the syntax
///
/// `A001` `NO` Permission denied is a failed server completion: `A001` matches the request's
/// tag, `NO` means the operation was refused, and Permission denied is human-readable
/// explanation. The originating request is not shown, so this line alone does not say
/// which mailbox (folder-like server container) or message was involved.
///
/// Other examples below are Swift/local failures rather than wire messages. A capability
/// such as `IDLE` advertises an optional operation, not a folder or login credential.
/// The timeout's `60` is seconds, not a message position, `UID`, or server response code.
/// Brackets around a response code, when present, mark structured diagnostic metadata.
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
/// Illustrative inputs and current mappings; identifiers and server text may vary.
///
/// A payload-producing handler can create commandFailed(`"Permission denied"`);
/// the outer execute method currently replaces that with a command-level failure text.
///
/// Missing active channel -> notConnected before a command is sent.
/// Missing advertised `IDLE` token -> capabilityNotSupported when idle() checks support.
/// A scheduled timeout constructs timedOut(seconds: `60`), but execute can wrap the failure
/// before it reaches the caller. Not every public case is emitted by every operation.
///
/// IMAPError(existingIMAPError) preserves its case; an unrelated Error becomes underlying.
/// Equality compares description strings, so equal descriptions do not establish that
/// two underlying failures have the same identity or diagnostics.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
