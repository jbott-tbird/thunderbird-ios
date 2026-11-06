// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import Foundation
import MIME
import NIOIMAPCore
import NIOCore

/// A label exposed through Gmail's `X-GM-LABELS` extension.
///
/// See [Gmail IMAP extensions](https://developers.google.com/workspace/gmail/imap/imap-extensions).
///

public typealias GmailLabel = NIOIMAPCore.GmailLabel

/// ## Swift usage
///
/// ```swift
/// let label = GmailLabel(ByteBuffer(string: "Work Projects"))
/// let displayName = label.description
/// ```
///
/// This locally constructs and formats a label. It does not add the label to a message; Gmail label
/// updates require the corresponding supported STORE operation.
///
/// ## Purpose
///
/// Adds a display representation and sample label values to Gmail labels.
///
/// ## Overview
///
/// Use the display string when showing labels fetched from a Gmail-backed account.
/// The NIOIMAP display conversion tries modified UTF-7, then falls back to lossy UTF-8.
/// The sample labels
/// are fixtures for tests, not a list downloaded from a user's server.
///
/// Gmail's `X-GM-EXT-1` guide defines `X-GM-LABELS` for retrieving and modifying labels.
/// This is a vendor extension rather than a baseline IMAP RFC flag list. Labels can
/// organize one message in several views, while system flags describe message state.

extension GmailLabel: @retroactive CustomStringConvertible {

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String { makeDisplayString() }

    // MARK: Sample data for tests
    /// Sample starred and important labels used by tests.

    public static let testLabels = [
        GmailLabel(ByteBuffer(string: "\\starred")),
        GmailLabel(ByteBuffer(string: "\\important"))
    ]
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Extensions-GmailLabel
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
/// S: * 2 FETCH (X-GM-LABELS (\Inbox "Work Projects"))
/// ```
///
/// #### Example 2
///
/// ```imap
/// S: * 2 FETCH (X-GM-LABELS ())
/// ```
///
///
/// ### Reading the syntax
///
/// In * `2` `FETCH`, `2` is the message position in the selected mailbox (folder-like container),
/// not a Gmail ID or `UID`. `X-GM-LABELS` is Gmail's field for the message's labels, and the
/// parenthesized list contains `\Inbox` and Work Projects. Quotes make the two words one
/// label; `\Inbox` names a system label. These labels are not ordinary Seen/Answered flags.
///
/// Gmail exposes labels through its IMAP mailbox/folder views, so one message can appear
/// in several views. `X-GM-LABELS` () means an explicitly empty label set, not no message.
/// The fixture labels `\starred` and `\important` are local sample values, not commands.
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
/// Gmail returns two label values: a system label and a user label containing a space.
/// The component bridge stores a Set<GmailLabel>; display uses makeDisplayString().
/// Quoted-string delimiters belong to the wire representation, not the label's text.
///
/// The label set is explicitly empty, which replaces an earlier label set during merging.
/// The local testLabels fixtures contain `\starred` and `\important`; they are not a
/// server discovery result and do not enumerate every Gmail system label.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
