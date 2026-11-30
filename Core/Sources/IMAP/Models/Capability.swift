// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import NIOCore
import NIOIMAPCore

/// ## Swift usage
///
/// ```swift
/// let capability = Capability(rawValue: "AUTH=PLAIN")!
/// let name = capability.label // AUTH
/// let mechanism = capability.value // PLAIN
/// let supported: Set<Capability> = [.idle, .objectID]
/// ```
///
/// Parse one nonempty advertised token, not the whole response line. The forced unwrap is safe for this
/// fixed nonempty literal; handle nil for arbitrary user-provided strings. This local set is only
/// illustrative, not a substitute for the server’s real advertisements.
///
/// ## Purpose
///
/// One feature token advertised by an IMAP server in a `CAPABILITY` response.
///
/// ## Overview
///
/// Use these tokens to decide which optional commands, fetch fields, or authentication
/// mechanisms can be attempted. The client refreshes its cache on connection and merges
/// nonempty lists returned during authentication; a token advertises support rather than
/// executing an operation or carrying that operation's result.
///
/// ## Protocol context
///
/// RFC 3501 defines `CAPABILITY` discovery and AUTH= mechanism names. Extension documents
/// assign meanings to tokens such as `IDLE`, `CONDSTORE`, and `OBJECTID`; the IANA registry lists
/// registered names. This type preserves the supplied string exactly, so equality and set
/// membership reflect stored spelling rather than case-normalized protocol comparison.
///
/// For example, `"* CAPABILITY IMAP4rev1 IDLE AUTH=PLAIN"`
/// advertises three tokens:
/// - `IMAP4rev1`: the server supports revision 1 of the IMAP4 protocol, which defines
///   the baseline commands for accessing and managing mailboxes and messages.
/// - `IDLE`: the server supports waiting for mailbox change notifications over an
///   open connection, so the client does not have to keep polling for changes.
/// - `AUTH=PLAIN`: the server supports the `PLAIN` SASL authentication mechanism,
///   which sends credentials without encrypting them itself; TLS protects them
///   in transit. This advertises an available login method, not an actual password.
///
/// The leading `"* CAPABILITY"` identifies an untagged capability response;
/// it is response syntax, not one of the advertised feature tokens.
///
/// Each instance stores one token, such as `"IDLE"` or `"AUTH=PLAIN"`, so the client
/// can check which commands, extensions, and authentication mechanisms it may use.
/// These describe server features, rather than containing email or mailbox data.
///
/// See [RFC 3501, section 6.1.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.1.1)
/// and the [IANA IMAP capability
/// registry](https://www.iana.org/assignments/imap-capabilities/imap-capabilities.xhtml).

public struct Capability: CustomStringConvertible, Equatable, Hashable, RawRepresentable, Sendable {
    /// `CONDSTORE` (Conditional `STORE`): helps clients synchronize message flags
    /// such as read/unread and starred, and detect conflicting updates.
    ///
    /// The server assigns each message a modification sequence (`MODSEQ`): an
    /// increasing number that changes when its metadata, such as flags, changes.
    /// This is a version marker, not a message ID or timestamp. A client can save
    /// its sync position and use `CHANGEDSINCE` to fetch subsequent flag changes
    /// instead of fetching the flags of every message again.
    ///
    /// For updates, `UNCHANGEDSINCE` means "apply this flag change only if the
    /// message has not changed since this version." For example, if this client
    /// last saw `MODSEQ` 42 but another client changes the flags to `MODSEQ` 43,
    /// an update conditioned on 42 is skipped and reported as `MODIFIED`.
    /// The client can then fetch the current flags and reconcile the conflict.
    ///
    /// See [RFC 7162, section 3.1](https://www.rfc-editor.org/rfc/rfc7162.html#section-3.1).

    public static var condStore: Self { Capability(.condStore) }

    /// `IDLE`: allows server notifications while the connection waits.
    ///
    /// See [RFC 2177](https://www.rfc-editor.org/rfc/rfc2177.html).

    public static var idle: Self { Capability(.idle) }

    /// `LIST-EXTENDED`: lets `LIST` take selection and return options, such as `RETURN (SUBSCRIBED)`.
    ///
    /// A client must not send a `LIST` option to a server that doesn't advertise it.
    /// See [RFC 5258, section 3](https://www.rfc-editor.org/rfc/rfc5258.html#section-3).

    public static var listExtended: Self { Capability(.listExtended) }

    /// `LIST-STATUS`: lets `LIST` return each mailbox's status, such as its unread count, through `RETURN (STATUS (...))`.
    ///
    /// See [RFC 5819](https://www.rfc-editor.org/rfc/rfc5819.html).

    public static var listStatus: Self { Capability(.listStatus) }

    /// `X-GM-EXT-1`: enables Gmail labels, message/thread IDs, and search extensions.
    ///
    /// See [Gmail IMAP extensions](https://developers.google.com/workspace/gmail/imap/imap-extensions).

    public static var gmailExtensions: Self { Capability(.gmailExtensions) }

    /// Bare `APPENDLIMIT`: enables discovering the append size limit separately for each mailbox.
    ///
    /// See [RFC 7889, section 3](https://www.rfc-editor.org/rfc/rfc7889.html#section-3).

    public static var mailboxSpecificAppendLimit: Self { Capability(.mailboxSpecificAppendLimit) }

    /// `OBJECTID`: the standardized IMAP object identifier extension (RFC 8474).
    /// Servers advertise this token in their `CAPABILITY` response to indicate
    /// support for the following server-assigned identifiers:
    ///
    /// - `MAILBOXID`: identifies a mailbox even when it is renamed.
    /// - `EMAILID`: identifies a message independently of its mailbox-specific
    ///   `UID`, helping clients recognize the same message across mailboxes.
    /// - `THREADID`: groups related messages into a thread. A server without
    ///   threading support returns `NIL` for this value.
    ///
    /// These identifiers help clients reuse cached data when mailboxes are
    /// renamed or messages change location. This property represents support
    /// for the extension; it does not contain an individual object's identifier.
    ///
    /// See [RFC 8474](https://www.rfc-editor.org/rfc/rfc8474.html).

    public static var objectID: Self { Capability(.objectID) }

    /// `PREVIEW`: allows fetching server-generated message previews.
    ///
    /// See [RFC 8970](https://www.rfc-editor.org/rfc/rfc8970.html).

    public static var preview: Self { Capability(.preview) }

    /// `SASL-IR`: allows the initial SASL response within `AUTHENTICATE`.
    ///
    /// See [RFC 4959](https://www.rfc-editor.org/rfc/rfc4959.html).

    public static var saslIR: Self { Capability(.saslIR) }

    /// `UIDPLUS`: reports assigned `APPEND`/`COPY` UIDs and supports targeted `UID` `EXPUNGE`.
    ///
    /// See [RFC 4315](https://www.rfc-editor.org/rfc/rfc4315.html).

    public static var uidPlus: Self { Capability(.uidPlus) }

    /// ## Swift usage
    ///
    /// ```swift
    /// let kind: Capability.Status = .size
    /// let token = Capability.status(kind)
    /// let advertisedName = token.rawValue // STATUS=SIZE
    /// ```
    ///
    /// Choose the status capability kind and turn it into a feature token. This does not request a mailbox
    /// size or contain the returned byte count.
    ///
    /// ## Purpose
    ///
    /// Additional mailbox status information advertised through a `STATUS=...` capability.
    ///
    /// ## Overview
    ///
    /// Use this nested kind when constructing a `STATUS=` capability token rather than
    /// confusing the token with a returned mailbox size. The size case becomes `STATUS=SIZE`
    /// through Capability.status, but its own raw value is only `SIZE`.
    ///
    /// ## Protocol context
    ///
    /// RFC 8438 adds a way to request the sum of message storage sizes with `STATUS` `SIZE`.
    /// The advertised token enables that request; an actual byte total arrives separately
    /// in the mailbox's `STATUS` response.

    public enum Status: String, CustomStringConvertible, Sendable {
        /// `STATUS=SIZE`: supports requesting the mailbox's total message size in bytes.

        case size = "SIZE"

        // MARK: CustomStringConvertible
        /// The capability token or status kind exactly as stored.

        public var description: String { rawValue }
    }

    /// Creates a status capability token, such as `STATUS=SIZE`.
    ///
    /// - Parameter status: The additional `STATUS` feature to represent.
    /// - Returns: The corresponding capability token.
    ///
    /// See [RFC 8438](https://www.rfc-editor.org/rfc/rfc8438.html).

    public static func status(_ status: Status) -> Self {
        Capability(.status(NIOIMAPCore.Capability.StatusKind(stringLiteral: status.rawValue)))
    }

    /// Creates an authentication capability token, such as `AUTH=PLAIN`.
    ///
    /// - Parameter mechanism: The SASL mechanism advertised by the server.
    /// - Returns: The corresponding `AUTH=` token.
    ///
    /// See [RFC 3501, section 6.2.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.2.2).

    public static func authenticate(_ mechanism: Authentication.Mechanism) -> Self {
        Capability(.authenticate(mechanism))
    }

    /// The token name before `=`, such as `AUTH`; a bare token like `IDLE` is its own label.

    public var label: String { components[0] }

    /// The parameter when the token contains exactly one `=`, such as `PLAIN` in `AUTH=PLAIN`.
    ///
    /// Returns `nil` for bare tokens or tokens with multiple equals signs.

    public var value: String? {
        components.count == 2 ? components[1] : nil
    }

    /// - Warning: This initializer is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Bridges an NIOIMAP capability into its textual token.
    ///
    /// - Parameter capability: A parsed capability with a nonempty name.

    init(_ capability: NIOIMAPCore.Capability) {
        self.init(rawValue: capability.rawValue)!
    }

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The raw token split at every equals sign.

    private var components: [String] { rawValue.components(separatedBy: "=") }

    // MARK: CustomStringConvertible
    /// The capability token or status kind exactly as stored.

    public var description: String { rawValue }

    // MARK: RawRepresentable
    /// The complete capability token as received from the server, such as `AUTH=PLAIN`.

    public let rawValue: String

    /// Creates a capability from a nonempty raw token.
    ///
    /// - Parameter rawValue: The complete token, such as `IDLE` or `AUTH=PLAIN`.
    /// - Returns: `nil` only when the supplied string is empty.
    ///
    /// The token is preserved verbatim; no case normalization or protocol syntax validation is performed.

    public init?(rawValue: String) {
        guard !rawValue.isEmpty else {
            return nil
        }
        self.rawValue = rawValue
    }
}

/// - Warning: This extension is not public. It groups IMAP implementation helpers whose default access is limited to this Swift source file.
///
/// ## Swift usage
///
/// ```swift
/// let parsed = NIOIMAPCore.Capability("AUTH=PLAIN")
/// let token = parsed.rawValue // AUTH=PLAIN
/// ```
///
/// Only in Capability.swift, reconstruct the raw token while bridging the dependency type. This
/// accessor is distinct from the domain Capability.rawValue property.
///
/// ## Purpose
///
/// Reconstructs a capability token from its name and optional parameter.
///
/// ## Overview
///
/// Use this when converting a parsed NIO capability into the domain raw string. A
/// nonempty parameter is joined with =; a missing or empty parameter yields the bare name.
/// This reconstructs an individual feature token rather than the full `CAPABILITY` line.
///
/// ## Protocol context
///
/// RFC 3501 and its extension registries distinguish bare feature names from parameterized
/// tokens such as `AUTH=PLAIN`. This helper does not normalize case or validate token syntax.

private extension NIOIMAPCore.Capability {
    /// The complete token reconstructed from the NIOIMAP name and optional nonempty value.

    var rawValue: String { (value ?? "").isEmpty ? "\(name)" : "\(name)=\(value!)" }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Models-Capability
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
/// S: * CAPABILITY IMAP4rev1 IDLE AUTH=PLAIN STATUS=SIZE
/// S: A001 OK CAPABILITY completed
/// ```
///
///
/// ### Reading the syntax
///
/// `CAPABILITY` has no arguments and asks what features the server advertises. It does
/// not fetch messages or mailbox names. A mailbox is the message container normally
/// shown as a folder; capability discovery needs no selected working mailbox.
///
/// Each space-separated word after * `CAPABILITY` is one token: `IMAP4rev1` is the base
/// revision, `IDLE` enables pushed changes, `AUTH=PLAIN` advertises a SASL login mechanism,
/// and `STATUS=SIZE` advertises mailbox-size reporting. = joins a name and its parameter;
/// none of these tokens is an actual password, byte total, or message identifier.
/// The Swift constructor examples below test token representation, not new commands;
/// A=B=C is deliberately a model edge case rather than recommended IMAP feature syntax.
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
///
/// Four Capability values are produced, not one value containing the entire line.
/// Token `AUTH=PLAIN` -> label AUTH, value `PLAIN`, rawValue `AUTH=PLAIN`.
/// Token `IDLE` -> label `IDLE`, value nil. `STATUS=SIZE` advertises a request, not a byte total.
///
/// Capability(rawValue: `""`) -> nil.
/// Capability(rawValue: `"A=B=C"`) -> accepted raw string; label A, value nil because the
/// split has more than two components. This is model behavior, not validated IMAP syntax.
/// An empty NIO capability parameter is reconstructed as a bare name, without =.
/// Token case is preserved; two differently cased raw strings compare differently here.
/// See More capability conversations below for longer feature combinations.
///
///
/// ### More capability conversations
///
/// `C:` and `S:` identify client/server direction and are not transmitted. `A001` through
/// `A004` are arbitrary client-chosen tags echoed by completion replies. `CAPABILITY` has
/// no arguments: it asks which features are available, without choosing a mailbox.
/// A mailbox is the folder-like message container used for later message operations.
/// A leading `* CAPABILITY` introduces the untagged feature list; tagged `OK` confirms
/// that discovery completed. Space-separated tokens are features, not message records.
/// Each example below is an independent session; the final words are server prose.
///
/// `C:` marks data sent by the client; `S:` marks data received from the server.
/// These prefixes are explanatory and are not part of the actual IMAP data.
/// Each response below belongs to a separate example connection.
///
/// #### Basic protocol and authentication support
///
/// ```text
/// C: A001 CAPABILITY
/// S: * CAPABILITY IMAP4rev1 AUTH=PLAIN
/// S: A001 OK CAPABILITY completed
/// ```
///
/// `IMAP4rev1` advertises the baseline protocol. `AUTH=PLAIN` advertises an available
/// login mechanism; it does not contain credentials. `PLAIN` does not encrypt
/// credentials itself, so TLS must protect them in transit. The line beginning
/// with `"*"` carries the capability list. `A001` matches the client's command tag;
/// the final `OK` line confirms that the command succeeded.
///
/// #### Mailbox notifications and efficient flag synchronization
///
/// ```text
/// C: A002 CAPABILITY
/// S: * CAPABILITY IMAP4rev1 IDLE CONDSTORE UIDPLUS
/// S: A002 OK CAPABILITY completed
/// ```
///
/// `IDLE` allows mailbox change notifications. `CONDSTORE` supports fetching flag
/// changes since a saved version and detecting conflicting flag updates.
/// `UIDPLUS` reports assigned UIDs for `APPEND`/`COPY` and allows targeted expunges.
/// These tokens advertise features; this response contains no actual messages.
///
/// #### Stable identifiers, message previews, and mailbox size reporting
///
/// ```text
/// C: A003 CAPABILITY
/// S: * CAPABILITY IMAP4rev1 OBJECTID PREVIEW STATUS=SIZE APPENDLIMIT=52428800
/// S: A003 OK CAPABILITY completed
/// ```
///
/// `OBJECTID` supports `MAILBOXID`, `EMAILID`, and `THREADID` (which can be `NIL`).
/// `PREVIEW` supports fetching short message previews. `STATUS=SIZE` supports
/// requesting the total message size of a mailbox. `APPENDLIMIT=52428800`
/// advertises a maximum appended message size of 52,428,800 bytes (50 MiB).
/// The identifiers, previews, and mailbox sizes must be requested separately.
///
/// #### Gmail-specific features and an authentication optimization
///
/// ```text
/// C: A004 CAPABILITY
/// S: * CAPABILITY IMAP4rev1 X-GM-EXT-1 AUTH=PLAIN SASL-IR
/// S: A004 OK CAPABILITY completed
/// ```
///
/// `X-GM-EXT-1` advertises Gmail-specific labels, message/thread IDs, and search.
/// `SASL-IR` allows sending the first authentication response in the `AUTHENTICATE`
/// command itself, avoiding an extra exchange before sending that response.
/// This is a shortened example, not a complete Gmail capability list.
///
/// How individual tokens map to this type:
/// ```text
/// rawValue "IDLE"                 -> label "IDLE",        value nil
/// rawValue "AUTH=PLAIN"           -> label "AUTH",        value "PLAIN"
/// rawValue "STATUS=SIZE"          -> label "STATUS",      value "SIZE"
/// rawValue "APPENDLIMIT=52428800"  -> label "APPENDLIMIT", value "52428800"
/// ```
/// Each token becomes a separate Capability; the entire response line does not.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
