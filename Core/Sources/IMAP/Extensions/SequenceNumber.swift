// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import NIOIMAPCore

/// A one-based message position in the selected mailbox that can change after expunges.
///
/// See [RFC 3501, section 2.3.1.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-2.3.1.2).
///

public typealias SequenceNumber = NIOIMAPCore.SequenceNumber

/// A nonempty set of message sequence numbers or sequence-number ranges.

public typealias SequenceSet = NIOIMAPCore.MessageIdentifierSetNonEmpty<SequenceNumber>

/// ## Swift usage
///
/// ```swift
/// let position = SequenceNumber(rawValue: 2)
/// let label = position.description
/// ```
///
/// Display the current second position. This number can refer to a different message after an expunge;
/// it is not a persistent UID.
///
/// ## Purpose
///
/// Provides a readable representation of an IMAP sequence number.
///
/// ## Overview
///
/// Use the readable value when logging `FETCH` responses or explaining which current
/// message position an event affects. The extension forwards NIOIMAP's debugDescription;
/// it does not convert the number into a `UID` or keep it stable as the mailbox changes.
///
/// ## Protocol context
///
/// RFC 3501 section 2.3.1.2 defines one-based positions. `EXPUNGE` removes one position
/// and shifts higher positions down, so a cached sequence number can identify a different
/// message after a deletion.

extension SequenceNumber: @retroactive CustomStringConvertible {

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String { debugDescription }
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let position = SequenceNumber(rawValue: 2)
/// let messages = SequenceSet(position)
/// ```
///
/// Inside the IMAP module, create a nonempty set containing one current position. This does not select
/// every position from 2 onward.
///
/// ## Purpose
///
/// Constructs a sequence-number set containing one message.
///
/// ## Overview
///
/// Use this initializer when a single-message operation needs the same nonempty-set
/// interface as a multi-message `FETCH`. It creates a range whose start and end are the
/// same position; it does not mean every message from that position onward.
///
/// ## Protocol context
///
/// RFC 3501 sequence sets can contain individual positions or ranges. This helper
/// constructs one singleton only; the underlying NIOIMAP type supports broader sets.

extension SequenceSet {
    /// Creates a singleton sequence set.
    ///
    /// - Parameter sequenceNumber: The message position in the selected mailbox.

    init(_ sequenceNumber: SequenceNumber) {
        self.init(range: MessageIdentifierRange(sequenceNumber))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Extensions-SequenceNumber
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
/// #### Example 2
///
/// ```imap
/// S: * 2 EXPUNGE
/// ```
///
///
/// ### Reading the syntax
///
/// `FETCH` responses describe messages in the selected mailbox, the server container
/// usually shown as a folder. In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `2` is its current
/// one-based position, `101` is the mailbox `UID`, and `\Seen` means read. Parentheses group
/// requested/returned fields and the nested flag list. A `UID` survives position shifts
/// while the same mailbox's `UIDVALIDITY` remains valid.
///
/// `2` `EXPUNGE` reports removal of position `2`; higher positions then move down by one.
/// For commands, `2:3` includes positions `2` and `3`; `2:5` includes `2`, `3`, `4`, and `5`. A colon
/// forms an inclusive range, while `2,5` picks only `2` and `5`. A single `2` picks just position `2`.
/// Within a sequence set * denotes the highest current position; that differs from a
/// leading * introducing an untagged server response or * inside a `LIST` name pattern.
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
/// Sequence number: `2`. `UID`: `101`. These identify position and stable mailbox identity
/// respectively, and are not interchangeable even when their numeric values happen to match.
///
/// The old position `2` is removed. The message formerly at `3` is now at `2`.
/// SequenceSet(position `2`) represents only that current position, not positions `2` onward.
/// Formatting a SequenceNumber forwards its NIOIMAP debugDescription.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
