// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import NIOIMAPCore

/// An IMAP system flag or keyword associated with a message.
///
/// See [RFC 3501, section 2.3.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-2.3.2).
///

public typealias Flag = NIOIMAPCore.Flag

/// ## Swift usage
///
/// ```swift
/// let flag: Flag = .seen
/// let label = flag.description
/// ```
///
/// Obtain the protocol spelling of a flag for diagnostics. This does not mark any server message read;
/// a STORE operation is needed for that state change.
///
/// ## Purpose
///
/// Provides the protocol spelling of a message flag for display and logging.
///
/// ## Overview
///
/// Use this representation in logging or when explaining a message's state. The string
/// comes from NIOIMAP's flag conversion; this extension does not maintain local state
/// or send a `STORE` command when a flag is displayed.
///
/// ## Protocol context
///
/// RFC 3501 section 2.3.2 distinguishes system flags such as Seen and Answered from
/// user-defined keywords. Deleted marks a message for later removal; displaying or
/// setting that flag is distinct from actually expunging the message.

extension Flag: @retroactive CustomStringConvertible {

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String { String(self) }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Extensions-Flag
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
/// S: * 2 FETCH (FLAGS (\Seen \Flagged project))
/// ```
///
/// #### Example 2
///
/// ```imap
/// S: * 2 FETCH (FLAGS ())
/// ```
///
/// #### Example 3
///
/// ```imap
/// S: * 2 FETCH (FLAGS (\Deleted))
/// ```
///
/// #### Example 4
///
/// ```imap
/// S: * 2 EXPUNGE
/// ```
///
///
/// ### Reading the syntax
///
/// `FLAGS` is a message-state field inside a `FETCH` response. In * `2` `FETCH`, `2` is the
/// message's current position in the selected mailbox (folder-like server container),
/// not its `UID`. UIDs are separate identifiers stable within a mailbox/`UIDVALIDITY`.
///
/// The nested parentheses list flags: `\Seen` means read, `\Flagged` means starred/flagged,
/// and project is a custom keyword without a system backslash. `FLAGS` () explicitly
/// lists zero flags. `\Deleted` marks a message for later permanent removal; it does
/// not delete a mailbox/folder. * `2` `EXPUNGE` later says current position `2` was removed,
/// so higher positions shift. Neither line requests that the client copy a message.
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
/// The flag set has two system flags, Seen and Flagged, plus the keyword project.
/// Description renders each individual flag using its NIOIMAP spelling.
///
/// The returned flag set is empty; this differs from not receiving a flag update.
///
/// The message is marked for deletion but may still be fetched until expunged.
/// This later event removes the sequence position; it is not another flag value.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
