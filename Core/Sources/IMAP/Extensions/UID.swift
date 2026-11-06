// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import NIOIMAPCore

/// An identifier stable within a mailbox while its `UIDVALIDITY` value is unchanged.
///
/// See [RFC 3501, section 2.3.1.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-2.3.1.1).
///

public typealias UID = NIOIMAPCore.UID

/// A nonempty set of message UIDs or `UID` ranges.

public typealias UIDSet = NIOIMAPCore.UIDSetNonEmpty

/// ## Swift usage
///
/// ```swift
/// let uid = UID(rawValue: 101)
/// let label = uid.description
/// ```
///
/// Display a mailbox-scoped identifier. Retain the associated mailbox identity and UIDVALIDITY when
/// caching it.
///
/// ## Purpose
///
/// Provides a readable representation of an IMAP `UID`.
///
/// ## Overview
///
/// Use the readable value when logging stable message selections or matching a fetched
/// Message.uid to a cached record. The formatting comes from NIOIMAP's debugDescription;
/// this extension neither assigns identifiers nor translates them across mailboxes.
///
/// ## Protocol context
///
/// RFC 3501 section 2.3.1.1 makes a `UID` meaningful together with mailbox identity and
/// `UIDVALIDITY`. It remains stable across sequence-number shifts, but copying a message
/// to another mailbox does not carry the source mailbox's `UID` into the destination.

extension UID: @retroactive CustomStringConvertible {

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String { debugDescription }
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let uid = UID(rawValue: 101)
/// let messages = UIDSet(uid)
/// ```
///
/// Inside the IMAP module, create a singleton UID set for a request such as UID FETCH. It contains no
/// sequence-number selection.
///
/// ## Purpose
///
/// Constructs a `UID` set containing one message.
///
/// ## Overview
///
/// Use this initializer when fetching one known `UID` through an API that accepts a
/// nonempty set. The range contains that `UID` alone, so nonexistent messages can still
/// produce an empty successful fetch result rather than a different message.
///
/// ## Protocol context
///
/// RFC 3501's `UID` form interprets the sequence-set syntax as UIDs. This helper only
/// constructs the set; it does not validate whether the mailbox currently contains it.

extension UIDSet {
    /// Creates a singleton `UID` set.
    ///
    /// - Parameter uid: The message `UID` in the target mailbox.

    init(_ uid: UID) {
        self.init(range: MessageIdentifierRange(uid))
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Extensions-UID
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
/// S: * OK [UIDVALIDITY 777] UIDs valid
/// S: * 2 FETCH (UID 101 FLAGS (\Seen))
/// ```
///
///
/// ### Reading the syntax
///
/// A mailbox is a server message container, usually displayed as a folder. `SELECT`
/// opens one as the working mailbox before position/UID-based operations. `UIDVALIDITY`
/// `777` is that mailbox's identifier-generation marker, not a `UID` assigned to a message.
///
/// In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `2` is current position, `101` is `UID`, and
/// `\Seen`
/// means read. Parentheses group fields/flags. A position can shift after an expunge;
/// cache a `UID` together with mailbox identity and `UIDVALIDITY` instead. A changed
/// `UIDVALIDITY` means the old `UID` association must be reconsidered.
/// `UID` ranges such as `101:105` include existing UIDs between those endpoints, with possible
/// gaps; they do not select positions `101` through `105`. `UID COPY` copies to a named
/// destination mailbox, where the copy can receive a different `UID`, such as `501`.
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
/// Cache association: this mailbox + `UIDVALIDITY` `777` + `UID` `101`.
/// An expunge of another message can change position `2` while `UID` `101` stays the same.
///
/// After `UIDVALIDITY` changes to `888`, an old cached `UID` `101` is no longer sufficient
/// to identify the same message. Re-establish the mailbox cache under the new validity.
/// UIDSet(`UID` `101`) denotes only `101`; it is not sequence position `101`.
/// `UID COPY` can create a new destination `UID`, such as `501`, for that message.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
