// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import EmailAddress
import Foundation
import MIME
import NIOIMAPCore

/// ## Swift usage
///
/// ```swift
/// let envelope = Envelope(subject: "Meeting", messageID: "<m1@example.test>")
/// let subject = envelope.subject
/// let recipients = envelope.to
/// ```
///
/// Build a local decoded header summary. Unspecified address lists default to empty; this construction
/// does not fetch headers or a message body.
///
/// ## Purpose
///
/// A decoded summary of message header metadata returned by IMAP `ENVELOPE`.
///
/// ## Overview
///
/// Use this for message-list metadata such as the subject, sender, recipients, and
/// sent date without requiring a full MIME body. It translates the structured NIOIMAP
/// envelope into the address interfaces used by the account layer. Missing/undecodable
/// subject or date values remain nil; absent address lists become empty collections.
///
/// ## Protocol context
///
/// RFC 3501 defines `ENVELOPE` as ten header-derived fields in a fixed order.
/// [RFC 5322](https://www.rfc-editor.org/rfc/rfc5322.html) defines the underlying message headers,
/// and [RFC 2047](https://www.rfc-editor.org/rfc/rfc2047.html) describes encoded header words.
/// These values describe the message, not the network SMTP envelope or delivery status.
///
/// Bridges NIOIMAP envelope values into domain addresses, a decoded subject, and a parsed date.
/// Message body data is held separately by ``Message``.
///
/// See [RFC 3501, section 7.4.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-7.4.2).

public struct Envelope: Sendable {
    /// The decoded Subject header, or `nil` if absent or undecodable.

    public let subject: String?

    /// The parsed message Date header, distinct from the server `INTERNALDATE`.

    public let date: InternetMessageDate?

    /// The message authors from the From header.

    public let from: [EmailAddressProtocol]

    /// The senders responsible for transmitting the message.

    public let sender: [EmailAddressProtocol]

    /// The Reply-To addresses for replies to this message.

    public let reply: [EmailAddressProtocol]

    /// The primary recipients.

    public let to: [EmailAddressProtocol]

    /// The carbon-copy recipients.

    public let cc: [EmailAddressProtocol]

    /// The blind-copy recipients exposed in the server envelope.

    public let bcc: [EmailAddressProtocol]

    /// The parent message identifier supplied by the envelope.

    public let inReplyTo: String?

    /// The Message-ID header value supplied by the envelope.

    public let messageID: String?

    /// Creates an envelope from already decoded header values.
    ///
    /// - Parameters:
    ///   - subject: The decoded subject, or `nil` if unavailable.
    ///   - date: The sender-provided message date and time zone.
    ///   - from: The message authors.
    ///   - sender: The agents responsible for sending the message.
    ///   - reply: The Reply-To addresses.
    ///   - to: The primary recipients.
    ///   - cc: The carbon-copy recipients.
    ///   - bcc: The blind-copy recipients exposed in the envelope.
    ///   - inReplyTo: The parent message identifier, when available.
    ///   - messageID: The message identifier from the header.

    public init(
        subject: String? = nil,
        date: InternetMessageDate? = nil,
        from: [EmailAddressProtocol] = [],
        sender: [EmailAddressProtocol] = [],
        reply: [EmailAddressProtocol] = [],
        to: [EmailAddressProtocol] = [],
        cc: [EmailAddressProtocol] = [],
        bcc: [EmailAddressProtocol] = [],
        inReplyTo: String? = nil,
        messageID: String? = nil,
    ) {
        self.subject = subject
        self.date = date
        self.from = from
        self.sender = sender
        self.reply = reply
        self.to = to
        self.cc = cc
        self.bcc = bcc
        self.inReplyTo = inReplyTo
        self.messageID = messageID
    }

    /// - Warning: This initializer is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Decodes an NIOIMAP envelope into domain metadata.
    ///
    /// - Parameter envelope: The structured server response.
    ///
    /// Subject or date decoding failures leave the respective optional field `nil`.

    init(_ envelope: NIOIMAPCore.Envelope) {
        subject = try? envelope.subject?.readableBytesView.description.headerDecoded()
        from = envelope.from.addresses
        sender = envelope.sender.addresses
        reply = envelope.reply.addresses
        to = envelope.to.addresses
        cc = envelope.cc.addresses
        bcc = envelope.bcc.addresses
        inReplyTo = String(envelope.inReplyTo)
        messageID = String(envelope.messageID)
        date = try? InternetMessageDate(internetMessageDate: envelope.date)
    }
}

// MARK: - String Extension
/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let identifier: NIOIMAPCore.MessageID? = NIOIMAPCore.MessageID("<m1@example.test>")
/// let text = String(identifier)
/// ```
///
/// Inside the IMAP module, convert an optional envelope message identifier. An absent identifier yields
/// nil rather than an invented message ID.
///
/// ## Purpose
///
/// Converts an optional NIOIMAP message identifier to a string.
///
/// ## Overview
///
/// Use this conversion for the optional Message-ID and In-Reply-To values in a parsed
/// envelope. An absent NIO identifier stays nil; a present identifier uses its existing
/// text conversion. The helper does not generate IDs, resolve reply chains, or validate
/// whether the referenced message is available.
///
/// ## Protocol context
///
/// RFC 5322 section 3.6.4 describes message identifiers as header-level references.
/// They are distinct from the mailbox UIDs assigned by IMAP.

extension String {
    /// Copies the textual form of a message identifier.
    ///
    /// - Parameter messageID: The optional protocol identifier.
    /// - Returns: `nil` when the identifier is absent.

    init?(_ messageID: NIOIMAPCore.MessageID?) {
        guard let messageID else {
            return nil
        }
        self.init(messageID)
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Models-Envelope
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
/// S: * 2 FETCH (ENVELOPE ("Tue, 03 Nov 2026 12:30:00 +0000" "Meeting" (("Avery" NIL "avery" "example.test")) (("Avery" NIL "avery" "example.test")) (("Avery" NIL "avery" "example.test")) ((NIL NIL "sam" "example.test")) NIL NIL NIL "<m1@example.test>"))
/// ```
///
///
/// ### Reading the syntax
///
/// `FETCH` reads fields of a message in the selected mailbox, the folder-like server
/// container currently open. In * `2` `FETCH`, `2` is current position, not a `UID`. `ENVELOPE`
/// asks for structured header metadata, not body text; its outer parentheses contain
/// ten fields. The next paragraph lists their order so each `NIL` can be interpreted.
///
/// The date is quoted text; Meeting is the quoted subject. Address lists contain tuples:
/// (`"Avery"` `NIL` `"avery"` `"example.test"`) means display name Avery, no source route,
/// local address part avery, and domain example.test. The resulting address is
/// avery@example.test; this address-local-part use of mailbox is different from folder.
/// `NIL` marks absent data, not the literal word nil in a header. <m1@example.test> is a
/// message-header identifier, not a mailbox `UID`. Encoded subject words are header text
/// encoding, not commands or equality comparisons.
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
/// Illustrative complete `ENVELOPE` attribute inside a `FETCH` response:
///
/// Field order: date, subject, from, sender, reply-to, to, cc, bcc, in-reply-to, message-id.
/// Result: subject Meeting, parsed header date, Avery as author/sender/reply address,
/// sam@example.test as recipient, empty cc/bcc, nil inReplyTo, and the message ID value.
/// This attribute contains no message body.
///
/// Subject `=?UTF-8?Q?Ren=C3=A9?=` -> decoded subject René.
/// An absent/undecodable date -> date nil; the rest of the envelope is still created.
/// The String helper maps an absent message identifier to nil rather than generating one.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
