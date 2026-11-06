// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

/// ## Swift usage
///
/// ```swift
/// let root = Namespace(.shared, delimiter: "/", prefix: "Shared/")
/// let mailboxName = root.prefix + "Team"
/// ```
///
/// Build a local namespace description and a name under its prefix. In a real session, use the
/// server-provided prefix/delimiter rather than assuming these sample values.
///
/// ## Purpose
///
/// A server namespace prefix, hierarchy delimiter, and access scope.
///
/// ## Overview
///
/// Use this to construct mailbox names under the appropriate personal or shared root
/// and to split their hierarchy using the delimiter returned by the server. Prefix and
/// scope are separate: an empty prefix can still be a valid personal namespace, while
/// a nil delimiter means a flat namespace with no hierarchical separator.
///
/// ## Protocol context
///
/// RFC 2342 lets a server describe personal, other-user, and shared namespaces so the
/// client need not guess server-specific folder prefixes. This value describes a root,
/// not a mailbox list, authentication permission check, or selected mailbox. Locally
/// constructed values default to a dot; server-derived values preserve the actual delimiter.
///
/// Flattens the three groups of an NIOIMAP namespace response while preserving scope.
/// See [RFC 2342](https://www.rfc-editor.org/rfc/rfc2342.html).

public struct Namespace: Hashable, Sendable {
    /// ## Swift usage
    ///
    /// ```swift
    /// let scope: Namespace.Scope = .shared
    /// let label = scope.description
    /// let root = Namespace(scope, delimiter: "/", prefix: "Shared/")
    /// ```
    ///
    /// Choose the shared group when constructing or classifying a namespace. Scope records the response
    /// category; it does not grant permissions.
    ///
    /// ## Purpose
    ///
    /// The response group identifying whose mailboxes a namespace contains.
    ///
    /// ## Overview
    ///
    /// Use the scope to filter or label namespace roots without inferring ownership from
    /// the prefix text. user refers to personal mailboxes, shared to shared roots, and other
    /// to other users' mailboxes. These tags preserve the RFC 2342 response groups; they do
    /// not themselves grant access or enumerate which users own each mailbox.

    public enum Scope: String, CaseIterable, CustomStringConvertible, Sendable {
        /// Personal mailboxes, shared mailboxes, and other users' mailboxes, respectively.

        case user, shared, other

        // MARK: CustomStringConvertible
        /// A readable representation for display and logging.

        public var description: String { rawValue }
    }

    /// The namespace group to which these mailboxes belong.

    public let scope: Scope

    /// The server hierarchy separator, or `nil` for a flat namespace.

    public let delimiter: Character?

    /// The prefix used when addressing mailboxes in this namespace.

    public let prefix: String

    /// Creates a namespace description.
    ///
    /// - Parameters:
    ///   - scope: The personal, shared, or other-user group.
    ///   - delimiter: The server hierarchy separator, or `nil` for a flat namespace; defaults to `.`.
    ///   - prefix: The namespace prefix prepended to mailbox names; empty by default.

    public init(_ scope: Scope, delimiter: Character? = .delimiter, prefix: String = "") {
        self.scope = scope
        self.delimiter = delimiter
        self.prefix = prefix
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Models-Namespace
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
/// S: * NAMESPACE (("" "/")) NIL (("Shared/" "/"))
/// ```
///
///
/// ### Reading the syntax
///
/// `NAMESPACE` is an argument-free discovery command, though only its response is shown.
/// It describes roots for mailbox names, the containers apps usually display as folders;
/// it does not list actual messages or select a working mailbox.
///
/// The three reply groups are personal, other-user, and shared, in that order. The
/// personal ((`""` `"/"`)) means one root with empty name prefix and / separator. `NIL` in
/// the second slot means no other-user group. ((`"Shared/"` `"/"`)) gives a shared prefix
/// and separator, allowing a name such as Shared/Team. Quotes delimit strings, and nested
/// parentheses group roots and their fields. (`"Flat"` `NIL`) has prefix Flat and no
/// separator, so `NIL` there describes a flat namespace rather than an absent entire group.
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
/// Domain values: Scope.user + prefix `""` + delimiter /, and Scope.shared + prefix Shared/
/// + delimiter /. The missing other-user group contributes no value to the array.
///
/// A shared child name Team under Shared/ addresses Shared/Team using that server prefix.
/// A namespace description (`"Flat"` `NIL`) yields delimiter nil, not the default dot.
/// Namespace(.user) constructed locally instead uses prefix `""` and delimiter . by default.
/// The model describes roots; use `LIST` to discover mailboxes within them.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
