// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import EmailAddress
import MIME
import NIOIMAPCore

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// func recipients(from elements: [EmailAddressListElement]) -> [EmailAddressProtocol] {
///     elements.addresses
/// }
/// ```
///
/// Inside the IMAP module, convert the address-list elements already supplied by the envelope decoder,
/// preserving their order and group structure.
///
/// ## Purpose
///
/// Converts IMAP envelope address lists into domain address values.
///
/// ## Overview
///
/// Use this when populating Envelope address fields from the parsed IMAP list. It maps
/// every element in order, preserving group elements rather than flattening all members
/// into one recipient list. No entries are filtered out by this collection helper.
///
/// ## Protocol context
///
/// RFC 3501's `ENVELOPE` grammar represents addresses structurally; RFC 5322 defines the
/// underlying mailbox/group header concepts. This bridge supplies the domain interface
/// used by message presentation code.

extension [EmailAddressListElement] {
    /// The domain address values in the same order as the IMAP list.

    var addresses: [EmailAddressProtocol] { map { $0.address } }
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// func recipient(from element: EmailAddressListElement) -> EmailAddressProtocol {
///     element.address
/// }
/// ```
///
/// Inside the IMAP module, bridge an existing individual or group element to the domain address
///
/// ## Purpose
///
/// Preserves individual addresses and address groups when bridging an IMAP envelope.
///
/// ## Overview
///
/// Use this to convert either an individual IMAP address or a named recipient group.
/// Individual addresses are formatted and fed to the domain address initializer. Groups
/// convert their children individually and retain a decoded group label, so callers can
/// present a group without losing the distinction between its label and its members.
/// The mapping follows the envelope-address structure described by RFC 3501 section 7.4.2.

extension EmailAddressListElement {
    /// The domain representation of an individual address or an address group.

    var address: EmailAddressProtocol {
        switch self {
        case .singleAddress(let address): EmailAddress(stringLiteral: "\(address)")
        case .group(let group): EmailAddress.Group(group.children.map { EmailAddress(stringLiteral: "\($0)") }, label: "\(group)")
        }
    }
}

/// ## Swift usage
///
/// ```swift
/// func groupLabel(_ group: NIOIMAPCore.EmailAddressGroup) -> String {
///     group.description
/// }
/// ```
///
/// Given a parsed envelope group, obtain its decoded display label. This does not flatten the group
/// into its individual recipients.
///
/// ## Purpose
///
/// Decodes an IMAP address group display name, falling back to the original text.
///
/// ## Overview
///
/// Use this to display the group label exposed by an IMAP envelope. Header-encoded text
/// is decoded for presentation; when decoding fails, the original UTF-8-decoded text
/// is returned so a damaged label is still inspectable. Child addresses are handled by
/// the separate list-element bridge.
///
/// ## Protocol context
///
/// RFC 2047 defines encoded words that carry non-ASCII header text. It governs this
/// label decoding, not address delivery, group expansion, or contact lookup.
///
/// Encoded header words follow [RFC 2047](https://www.rfc-editor.org/rfc/rfc2047.html).

extension NIOIMAPCore.EmailAddressGroup: @retroactive CustomStringConvertible {

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String {
        let description: String = groupName.readableBytesView.description
        return (try? description.headerDecoded()) ?? description
    }
}

/// ## Swift usage
///
/// ```swift
/// func addressLabel(_ address: NIOIMAPCore.EmailAddress) -> String {
///     address.description
/// }
/// ```
///
/// Given an existing decoded envelope address, render its mailbox/host and optional display name. An
/// incomplete mailbox or host produces an empty string.
///
/// ## Purpose
///
/// Formats an IMAP envelope address with an optional decoded display name.
///
/// ## Overview
///
/// Use this to turn the IMAP mailbox/host/name fields into display text for the domain
/// address initializer. A usable mailbox and host yield mailbox@host, optionally prefixed
/// by a decoded person name in the form Name <mailbox@host>. A missing mailbox or host
/// produces an empty string; this helper does not repair incomplete addresses.
///
/// ## Protocol context
///
/// RFC 3501 defines the envelope address tuple, while RFC 2047 defines encoded display
/// names. This implementation decodes that name but does not perform general address
/// validation or guarantee round-trippable quoting of every display-name character.
///
/// An absent or empty mailbox or host produces an empty string.
/// See [RFC 3501, section 7.4.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-7.4.2)
/// and [RFC 2047](https://www.rfc-editor.org/rfc/rfc2047.html).

extension NIOIMAPCore.EmailAddress: @retroactive CustomStringConvertible {

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String {
        guard let mailbox: String = mailbox?.readableBytesView.description,
            !mailbox.isEmpty,
            let host: String = host?.readableBytesView.description,
            !host.isEmpty
        else {
            return ""
        }
        let description: String = "\(mailbox)@\(host)"
        if let personName: String = try? personName?.readableBytesView.description.headerDecoded(),
            !personName.isEmpty
        {
            return "\(personName) <\(description)>"
        }
        return description
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Extensions-EmailAddress
/// }
///
/// ## Walkthrough
///
/// ### Examples in context
///
/// The following is the concrete input or protocol illustration discussed below; configuration and
/// buffer examples are not complete IMAP conversations.
///
/// ```imap
/// ("Avery" NIL "avery" "example.test")
/// ```
///
///
/// ### Reading the syntax
///
/// The parenthesized address tuple is part of an `ENVELOPE` response, not an IMAP command.
/// Its four fields are display name, optional source route, local mailbox part of the
/// email address, and host/domain. Here avery + @ + example.test forms the address;
/// this use of the word mailbox means the address's local part, not an IMAP folder.
/// `NIL` means an absent value. Quotes delimit strings, not characters of the address.
///
/// `=?UTF-8?Q?Ren=C3=A9?=` is an encoded header word: `UTF-8` names its character encoding,
/// Q names its encoded-word format, and `=C3=A9` supplies the `UTF-8` bytes for é. It is
/// not a command argument assigning a capability. Team is an address-group label;
/// it does not create a mail folder or select a working mailbox.
///
/// ### Results and implementation notes
///
/// Illustrative input and mapping; server text and identifiers can vary.
///
/// Input envelope address tuple (name, source route, mailbox, host):
///   (`"Avery"` `NIL` `"avery"` `"example.test"`)
/// Display result: Avery <avery@example.test>
/// Domain mapping: a single EmailAddressProtocol value in the same list position.
///
/// Input encoded name: `=?UTF-8?Q?Ren=C3=A9?=`
/// Decoded name: René; mailbox/host still supply the actual address.
/// A group labelled Team with two child addresses becomes one EmailAddress.Group
/// with two children, not two unrelated top-level entries.
///
/// Absent or empty mailbox/host -> empty display string. A failed encoded group-label
/// decode -> the original label text. These are conversion policies, not SMTP validation.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
