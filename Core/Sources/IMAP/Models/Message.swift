// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import Foundation
import MIME
import NIOIMAPCore

/// Fetched messages keyed by their current mailbox sequence numbers, including `UID FETCH` results.
///

public typealias MessageSet = [SequenceNumber: Message]

/// ## Swift usage
///
/// ```swift
/// let message = Message(
///     envelope: Envelope(subject: "Meeting"),
///     flags: [.seen],
///     uid: UID(rawValue: 101)
/// )
/// let subject = message.envelope.subject
/// ```
///
/// Construct a local snapshot with no body. A UID is meaningful only within its mailbox and
/// UIDVALIDITY; fields are populated according to the fetch attributes actually supplied.
///
/// ## Purpose
///
/// A snapshot of the message attributes and body data fetched from an IMAP server.
///
/// ## Overview
///
/// Use this as a partial fetched snapshot rather than assuming every property exists
/// after every request. Message-list fetches can populate metadata only; opening a message
/// can later provide full MIME bytes. Optional identifiers depend on advertised extensions,
/// and mailbox `UID` identity remains separate from message-header Message-ID identity.
///
/// ## Protocol context
///
/// RFC 3501 describes `FETCH` attributes such as `ENVELOPE`, `FLAGS`, `INTERNALDATE`, and `UID`.
/// RFC 8474 adds server object identifiers that help reuse cached data across locations;
/// Gmail's guide adds its own numeric message/thread IDs and label sets. The component
/// bridge accepts a subset of parsed attributes, so requesting a field does not guarantee
/// that this model stores it.
///
/// Fields depend on the requested attributes and advertised extensions.
/// See [RFC 3501, section 7.4.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-7.4.2),
/// [RFC 8474](https://www.rfc-editor.org/rfc/rfc8474.html), and
/// [Gmail IMAP extensions](https://developers.google.com/workspace/gmail/imap/imap-extensions).

public struct Message: Sendable {
    /// - Warning: This property is public to read, but its setter is fileprivate. Its value can be changed only within this Swift source file.
    ///
    /// The decoded MIME body, when fetched and successfully parsed.

    public fileprivate(set) var body: Body?

    /// - Warning: This property is public to read, but its setter is fileprivate. Its value can be changed only within this Swift source file.
    ///
    /// The server `OBJECTID` message identifier, independent of the mailbox `UID`.

    public fileprivate(set) var emailID: String?

    /// - Warning: This property is public to read, but its setter is fileprivate. Its value can be changed only within this Swift source file.
    ///
    /// The decoded header summary, empty until envelope data is provided.

    public fileprivate(set) var envelope: Envelope

    /// - Warning: This property is public to read, but its setter is fileprivate. Its value can be changed only within this Swift source file.
    ///
    /// The current system flags and user keywords.

    public fileprivate(set) var flags: Set<Flag>

    /// - Warning: This property is public to read, but its setter is fileprivate. Its value can be changed only within this Swift source file.
    ///
    /// The labels returned by Gmail's `X-GM-LABELS` extension.

    public fileprivate(set) var gmailLabels: Set<GmailLabel>

    /// - Warning: This property is public to read, but its setter is fileprivate. Its value can be changed only within this Swift source file.
    ///
    /// The Gmail `X-GM-MSGID` identifier.

    public fileprivate(set) var gmailMessageID: UInt64?

    /// - Warning: This property is public to read, but its setter is fileprivate. Its value can be changed only within this Swift source file.
    ///
    /// The Gmail `X-GM-THRID` identifier.

    public fileprivate(set) var gmailThreadID: UInt64?

    /// - Warning: This property is public to read, but its setter is fileprivate. Its value can be changed only within this Swift source file.
    ///
    /// The server-maintained message date, distinct from the sender's Date header.

    public fileprivate(set) var internalDate: Date?

    /// - Warning: This property is public to read, but its setter is fileprivate. Its value can be changed only within this Swift source file.
    ///
    /// The `OBJECTID` thread identifier, or `nil` when unavailable.

    public fileprivate(set) var threadID: String?

    /// - Warning: This property is public to read, but its setter is fileprivate. Its value can be changed only within this Swift source file.
    ///
    /// The `UID` scoped to the mailbox and its `UIDVALIDITY` value.

    public fileprivate(set) var uid: UID?

    /// Creates a message snapshot from decoded values.
    ///
    /// - Parameters:
    ///   - body: The decoded MIME content, if fetched.
    ///   - emailID: The server-assigned `OBJECTID` message identifier.
    ///   - envelope: The decoded header summary; defaults to an empty envelope.
    ///   - flags: The current flags, deduplicated into a set.
    ///   - gmailLabels: The Gmail labels, deduplicated into a set.
    ///   - gmailMessageID: The Gmail-specific message identifier.
    ///   - gmailThreadID: The Gmail-specific thread identifier.
    ///   - internalDate: The server-maintained message date.
    ///   - threadID: The `OBJECTID` thread identifier.
    ///   - uid: The mailbox-scoped message `UID`.

    public init(
        body: Body? = nil,
        emailID: String? = nil,
        envelope: Envelope = Envelope(),
        flags: [Flag] = [],
        gmailLabels: [GmailLabel] = [],
        gmailMessageID: UInt64? = nil,
        gmailThreadID: UInt64? = nil,
        internalDate: Date? = nil,
        threadID: String? = nil,
        uid: UID? = nil
    ) {
        self.body = body
        self.emailID = emailID
        self.envelope = envelope
        self.flags = Set(flags)
        self.gmailLabels = Set(gmailLabels)
        self.gmailMessageID = gmailMessageID
        self.gmailThreadID = gmailThreadID
        self.internalDate = internalDate
        self.threadID = threadID
        self.uid = uid
    }
}

/// ## Swift usage
///
/// ```swift
/// let original = Message(uid: UID(rawValue: 101))
/// let updated = original.merging([.flags([.seen])])
/// ```
///
/// Inside the IMAP module, apply a partial flag update while retaining the UID and other fields. This
/// changes the snapshot, not the server; sending a flag update requires STORE.
///
/// ## Purpose
///
/// Decodes fetched components and merges them into message snapshots.
///
/// ## Overview
///
/// Use the component pipeline to apply `FETCH` results and later metadata updates to the
/// same snapshot representation. Fields supplied by components replace earlier values;
/// fields not mentioned retain their current values. Body data is sent to the MIME Body
/// decoder, while body-structure components are currently ignored during the merge.
///
/// ## Protocol context
///
/// RFC 3501 permits partial `FETCH` responses, so merging an update is different from
/// replacing a complete message. This implementation does not retain `PREVIEW` or every
/// other NIOIMAP attribute, and failed body decoding replaces the body with nil.

extension Message {
    /// ## Swift usage
    ///
    /// ```swift
    /// let component = Message.Component.flags([.seen])
    /// let kind = component.id // flags
    /// let text = component.description
    /// ```
    ///
    /// Construct one decoded field update. Component equality uses identity rather than associated data, so
    /// equal identities do not establish equal flag sets.
    ///
    /// ## Purpose
    ///
    /// One decoded `FETCH` attribute or streamed body section.
    ///
    /// ## Overview
    ///
    /// Use these values to move decoded `FETCH` data between handlers and a Message snapshot.
    /// Simple attributes become typed cases; body literals are supplied separately by the
    /// streaming fetch collector. Unsupported or invalid attributes can produce no component.
    ///
    /// ## Protocol context
    ///
    /// RFC 3501 separates structured attributes from literal bytes. This representation
    /// follows that separation but is a domain subset rather than the entire response grammar.
    /// Its identity describes the field or body section, so two flags components with different
    /// payloads compare equal. This supports field identity, not deep message-value comparison.
    ///
    /// Equality compares component identities, including body section selectors, rather than payload

    public enum Component: CustomStringConvertible, Equatable, Identifiable, Sendable {
        /// Raw bytes for the associated `BODY` section selector.

        case bodyPart(SectionSpecifier, Data)

        /// The parsed MIME structure and whether extension data was included.

        case bodyStructure(BodyStructure, _ hasExtensionData: Bool = false)

        /// The `OBJECTID` `EMAILID` value.

        case emailID(String)

        /// The decoded message header summary.

        case envelope(Envelope)

        /// The current message flags and keywords.

        case flags(Set<Flag>)

        /// The Gmail label set.

        case gmailLabels(Set<GmailLabel>)

        /// The Gmail message identifier.

        case gmailMessageID(UInt64)

        /// The Gmail thread identifier.

        case gmailThreadID(UInt64)

        /// The server-maintained message date.

        case internalDate(Date)

        /// The `OBJECTID` `THREADID` value.

        case threadID(String)

        /// The mailbox-scoped `UID`.

        case uid(UID)

        /// - Warning: This initializer is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
        ///
        /// Converts a supported nonstreaming `FETCH` attribute into a message component.
        ///
        /// Shared by the fetch, `IDLE`, and `NOOP` response handlers.
        ///
        /// - Parameter attribute: The NIOIMAP attribute received from the server.
        /// - Returns: A component, or `nil` for unsupported attributes, invalid body structures,
        ///   undecodable dates, or absent thread identifiers.

        init?(_ attribute: MessageAttribute) {
            switch attribute {
            case .body(let structure, let hasExtensionData):
                switch structure {
                case .valid(let structure):
                    self = .bodyStructure(structure, hasExtensionData)
                case .invalid:
                    return nil
                }
            case .emailID(let emailID):
                self = .emailID(String(emailID))
            case .envelope(let envelope):
                self = .envelope(Envelope(envelope))
            case .flags(let flags):
                self = .flags(Set(flags))
            case .gmailLabels(let labels):
                self = .gmailLabels(Set(labels))
            case .gmailMessageID(let id):
                self = .gmailMessageID(id)
            case .gmailThreadID(let id):
                self = .gmailThreadID(id)
            case .internalDate(let serverMessageDate):
                guard let date: Date = try? Date(serverMessageDate: serverMessageDate) else {
                    return nil
                }
                self = .internalDate(date)
            case .threadID(let threadID):
                guard let threadID: String = String(threadID: threadID) else {
                    return nil
                }
                self = .threadID(threadID)
            case .uid(let uid):
                self = .uid(uid)
            default:
                return nil
            }
        }

        // MARK: CustomStringConvertible
        /// A readable representation for display and logging.

        public var description: String {
            switch self {
            case .bodyPart(_, let data): "\(id) (\(data))"
            case .bodyStructure(let structure, let hasExtensionsData): "\(id): \(structure)\(hasExtensionsData ? " (hasExtensionsData)" : "")"
            case .emailID(let id), .threadID(let id): "\(self.id): \(id)"
            case .envelope(let envelope): "\(id): \(envelope)"
            case .flags(let flags): "\(id): \(flags)"
            case .gmailLabels(let labels): "\(id): \(labels)"
            case .gmailMessageID(let id), .gmailThreadID(let id): "\(self.id): \(id)"
            case .internalDate(let date): "\(id): \(date)"
            case .uid(let uid): "\(id): \(uid)"
            }
        }

        // MARK: Equatable
        /// Compares component identities rather than associated payloads.
        ///
        /// - Parameters:
        ///   - lhs: The first component.
        ///   - rhs: The second component.
        /// - Returns: Whether both components have the same identity string.

        public static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.id == rhs.id
        }

        // MARK: Identifiable
        /// The component kind, including the section selector for a body part; payload data is excluded.

        public var id: String {
            switch self {
            case .bodyPart(let section, _): "bodyPart: \(section)"
            case .bodyStructure: "bodyStructure"
            case .emailID: "emailID"
            case .envelope: "envelope"
            case .flags: "flags"
            case .gmailLabels: "gmailLabels"
            case .gmailMessageID: "gmailMessageID"
            case .gmailThreadID: "gmailThreadID"
            case .internalDate: "internalDate"
            case .threadID: "threadID"
            case .uid: "uid"
            }
        }
    }

    /// - Warning: This method is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Returns a snapshot with the supplied components applied in order.
    ///
    /// - Parameter components: Updates to apply; later values replace earlier values for the same field.
    /// - Returns: The updated message.
    ///
    /// Body structures are ignored. Body-part data is passed to the MIME body decoder;
    /// a decoding failure leaves the body `nil`. Other component kinds update their corresponding fields.

    func merging(_ components: [Component]) -> Self {
        var message: Self = self
        for component in components {
            switch component {
            case .bodyPart(_, let data):
                message.body = try? Body(data)
            case .bodyStructure:
                break  // Only decode complete message body
            case .emailID(let emailID):
                message.emailID = emailID
            case .envelope(let envelope):
                message.envelope = envelope
            case .flags(let flags):
                message.flags = flags
            case .gmailLabels(let gmailLabels):
                message.gmailLabels = gmailLabels
            case .gmailMessageID(let gmailMessageID):
                message.gmailMessageID = gmailMessageID
            case .gmailThreadID(let gmailThreadID):
                message.gmailThreadID = gmailThreadID
            case .internalDate(let internalDate):
                message.internalDate = internalDate
            case .threadID(let threadID):
                message.threadID = threadID
            case .uid(let uid):
                message.uid = uid
            }
        }
        return message
    }

    /// - Warning: This initializer is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Creates a message by applying components to an empty snapshot.
    ///
    /// - Parameter components: Decoded attributes and body data in application order.

    init(_ components: [Component]) {
        self = Self().merging(components)
    }
}

/// ## Swift usage
///
/// ```swift
/// let batch: MessageSet = [2: Message(uid: UID(rawValue: 101)), 1: Message(uid: UID(rawValue: 100))]
/// let ordered = batch.messages
/// ```
///
/// Obtain message values in ascending sequence-number key order, here positions 1 then 2. This is not a
/// date sort or a UID-indexed dictionary.
///
/// ## Purpose
///
/// Exposes dictionary values in ascending sequence-number order.
///
/// ## Overview
///
/// Use messages when displaying a fetched batch in server mailbox order. A dictionary
/// keeps sequence numbers available for follow-up operations, while the computed array
/// sorts those keys before extracting the values. This is not sorting by date or `UID`.
///
/// ## Protocol context
///
/// RFC 3501 numbers `FETCH` responses by current mailbox position even for `UID FETCH`.
/// The ordering describes the selected mailbox at fetch time; expunges can invalidate
/// cached positions afterward.

extension MessageSet {

    /// Array of ``Message`` ordered by ascending ``SequenceNumber``

    public var messages: [Message] {
        var messages: [Message] = []
        for key in keys.sorted() {
            messages.append(self[key]!)
        }
        return messages
    }
}

/// - Warning: This extension is not public. It groups IMAP implementation helpers whose default access is limited to this Swift source file.
///
/// ## Swift usage
///
/// ```swift
/// let identifier: ThreadID? = ThreadID("thread-123")
/// let text = String(threadID: identifier)
/// ```
///
/// Only in Message.swift, convert an optional OBJECTID thread identifier to text. A nil identifier
/// yields nil and is not replaced by a subject-based thread guess.
///
/// ## Purpose
///
/// Converts optional `OBJECTID` thread identifiers to strings.
///
/// ## Overview
///
/// Use this when a parsed `OBJECTID` thread attribute can be `NIL`. A supplied identifier
/// is rendered through NIOIMAP's conversion; an absent one remains nil and the component
/// decoder skips that update. It does not manufacture a thread from subject or reply headers.
///
/// ## Protocol context
///
/// RFC 8474 permits `NIL` for `THREADID` when a server cannot provide the grouping. That
/// protocol absence is distinct from an empty message list or an absent Gmail thread ID.

private extension String {
    /// Copies a thread identifier when the server supplies one.
    ///
    /// - Parameter threadID: The optional identifier; IMAP `NIL` is represented as `nil`.
    /// - Returns: `nil` when no thread identifier is available.

    init?(threadID: ThreadID?) {
        guard let threadID else {
            return nil
        }
        self = Self(threadID)
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Models-Message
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
/// S: * 2 FETCH (UID 101 FLAGS (\Seen))
/// ```
///
///
/// ### Reading the syntax
///
/// The selected mailbox is the working server message container, usually shown as a
/// folder. In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `FETCH` supplies data about position `2`;
/// `UID` `101` identifies the message within that mailbox/`UIDVALIDITY`, and `\Seen` means read.
/// Parentheses group fields and the nested flag list. Positions can shift after expunges;
/// UIDs are not the same as the message's header Message-ID or array indexes.
///
/// The later flags([]), envelope(...), and bodyStructure notes describe Swift component
/// values, not additional wire commands. An empty flags collection removes earlier flags
/// when merged; an absent component leaves its earlier field untouched. A body structure
/// is a map of MIME parts, not those parts' actual bytes. `NIL` `THREADID` means the server
/// did not supply an `OBJECTID` thread identifier; it is not a thread named `NIL`.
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
/// Mapping: MessageSet key `2`, Message.uid `101`, flags containing Seen, default empty
/// envelope, and nil body. No complete header summary is implied by a flag-only fetch.
///
/// A later flags([]) component replaces the flag set with an empty set.
/// A later envelope(...) component replaces header metadata but leaves the `UID` intact.
/// A bodyStructure component alone does not populate Body; complete MIME bytes are needed
/// for that decoder path. Undecodable body bytes leave body nil.
///
/// Two flags components with different payloads compare equal because id is flags.
/// Body-part identity also includes its section selector, but excludes byte contents.
/// MessageSet.messages sorts by dictionary keys: keys `5` and `2` produce message order `2`, `5`.
/// A `NIL` `OBJECTID` `THREADID` produces no thread component, so an existing threadID is retained.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
