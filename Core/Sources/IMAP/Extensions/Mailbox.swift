// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import Foundation
import NIOCore
import NIOIMAPCore

/// The mailbox description returned by an IMAP `LIST` response.
///
/// See [RFC 3501, section 7.2.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-7.2.2).
///

public typealias Mailbox = NIOIMAPCore.MailboxInfo

/// ## Swift usage
///
/// ```swift
/// let name: Mailbox.Name = "INBOX"
/// let counters = Mailbox.Status(messageCount: 8)
/// ```
///
/// Use the nested aliases for protocol mailbox names and status values. The locally created counters
/// are sample data, not counts fetched from a server.
///
/// ## Purpose
///
/// Groups the underlying NIOIMAP mailbox types under the public mailbox alias.
///
/// ## Overview
///
/// Use these aliases to keep mailbox metadata, names, paths, and status types together
/// at call sites. They retain the underlying NIOIMAP representations; no new wrapper
/// object or automatic name/status conversion is introduced.
///
/// ## Protocol context
///
/// RFC 3501 distinguishes `LIST`'s hierarchy description from `STATUS` counters. A Mailbox
/// therefore does not by itself imply a selected mailbox, a loaded message list, or an
/// up-to-date unread count; the client returns accompanying status separately.

extension Mailbox {
    /// A mailbox attribute reported by `LIST`, such as a special-use or hierarchy marker.

    public typealias Attribute = NIOIMAPCore.MailboxInfo.Attribute

    /// The protocol representation of a mailbox name.

    public typealias Name = NIOIMAPCore.MailboxName

    /// A mailbox name paired with its hierarchy separator.

    public typealias Path = NIOIMAPCore.MailboxPath

    /// The optional counters and metadata reported for a mailbox.

    public typealias Status = NIOIMAPCore.MailboxStatus
}

/// ## Swift usage
///
/// ```swift
/// let explicitName = MailboxName("Work/Projects")
/// let literalName: MailboxName = "INBOX"
/// let displayName = explicitName.description
/// ```
///
/// Construct or display a name without sending a command. Use the hierarchy delimiter and name encoding
/// appropriate to the actual server.
///
/// ## Purpose
///
/// Constructs mailbox names from UTF-8 strings and exposes their UTF-8 description.
///
/// ## Overview
///
/// Use the initializers when constructing command arguments from a Swift string or
/// literal. They put UTF-8 bytes into NIOIMAP's MailboxName; description attempts to
/// read those same bytes as UTF-8 and falls back to an empty string on invalid data.
///
/// ## Protocol context
///
/// RFC 3501 section 5.1 defines mailbox names and the older modified UTF-7 convention
/// for international names. These convenience conversions do not implement that encoding
/// negotiation or conversion, and a display string is not proof that a name is wire-ready.

extension MailboxName: @retroactive CustomStringConvertible, @retroactive ExpressibleByStringLiteral {
    /// Creates a mailbox name from UTF-8 bytes.
    ///
    /// - Parameter string: The mailbox name; no mailbox-name encoding conversion is performed.

    public init(_ string: String) {
        self.init(ByteBuffer(string: string))
    }

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String { String(data: Data(bytes), encoding: .utf8) ?? "" }

    // MARK: ExpressibleByStringLiteral
    /// Creates a mailbox name from a string literal.
    ///
    /// - Parameter value: The UTF-8 mailbox name.

    public init(stringLiteral value: String) {
        self.init(value)
    }
}

/// ## Swift usage
///
/// ```swift
/// let path = try MailboxPath(
///     name: MailboxName("Work/Projects"),
///     pathSeparator: "/"
/// )
/// let folderLabel = path.lastPathComponent // Projects
/// let fullName = path.description // Work/Projects
/// ```
///
/// In a throwing context, display the last component using the path-specific separator. A nil separator
/// keeps the full name as one component.
///
/// ## Purpose
///
/// Displays mailbox paths and extracts the final component using the server delimiter.
///
/// ## Overview
///
/// Use lastPathComponent for a folder row label and description when the full server
/// name is needed. The component is split with this path's server-provided separator,
/// not a hard-coded slash or dot. A nil separator means the whole name is one component.
///
/// ## Protocol context
///
/// RFC 3501 `LIST` responses carry a hierarchy delimiter or `NIL` for a flat namespace.
/// This extension presents those values without rebuilding parent paths or interpreting
/// special-use attributes such as Archive or Trash.

extension MailboxPath: @retroactive CustomStringConvertible {
    /// The final mailbox name component using the server-provided separator, or the whole name if none exists.

    public var lastPathComponent: String {
        guard let pathSeparator else {
            return name.description
        }
        return name.description.components(separatedBy: "\(pathSeparator)").last!
    }

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String { name.description }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Extensions-Mailbox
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
/// S: * LIST (\HasNoChildren) "/" "Work/Projects"
/// ```
///
/// #### Example 2
///
/// ```imap
/// S: * LIST (\Noselect) "." "Work"
/// ```
///
///
/// ### Reading the syntax
///
/// `LIST` describes mailboxes, the server message containers usually displayed as folders.
/// In * `LIST` (`\HasNoChildren`) `"/"` `"Work/Projects"`, parentheses hold mailbox attributes,
/// / is the hierarchy separator, and Work/Projects is the full name. Quotes delimit
/// each string. With this separator, Projects is under Work. A dot-delimited server
/// would use Work.Projects instead; paths must follow the advertised separator.
///
/// `\HasNoChildren` says there are no subordinate mailboxes. `\Noselect` marks a hierarchy
/// node that cannot itself be opened for messages. These are mailbox attributes, not
/// message flags. A `NIL` separator means no hierarchy, so slash-containing text can be
/// a single unsplit name. `LIST` discovers names; `SELECT` opens one as the working mailbox.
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
/// Illustrative input and mapping; server text and identifiers can vary.
///
/// Mailbox path: full name Work/Projects, separator /, lastPathComponent Projects.
/// Attributes describe the folder; no message counts are implied by this `LIST` record.
///
/// A hierarchy node may be listed even when it cannot be selected for message access.
///
/// Name Work.Projects with separator . -> lastPathComponent Projects.
/// Name Work/Projects with separator nil -> lastPathComponent Work/Projects.
/// MailboxName(`"INBOX"`) stores `UTF-8` bytes and describes them as INBOX.
/// Invalid `UTF-8` bytes -> empty description; modified UTF-`7` is not decoded by this helper.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
