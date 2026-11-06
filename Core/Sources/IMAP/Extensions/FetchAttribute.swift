// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import NIOIMAPCore

/// An NIOIMAP attribute requested by `FETCH` or `UID FETCH`.
///

public typealias FetchAttribute = NIOIMAPCore.FetchAttribute

/// ## Swift usage
///
/// ```swift
/// let headerAttributes: [FetchAttribute] = .header
/// let completeAttributes: [FetchAttribute] = .complete
/// // Inside the IMAP module, using the actual server's capabilities:
/// let supported = headerAttributes.filtered([.objectID])
/// ```
///
/// The presets describe requests; they do not fetch data themselves. Filtering must use the real server
/// feature set. Use IMAPClient.fetch with the chosen attributes to execute a request.
///
/// ## Purpose
///
/// Provides fetch presets and removes extension attributes unsupported by a server.
///
/// ## Overview
///
/// Use header for a message-list load and complete when the user opens a full message.
/// Both presets include the standard metadata list, and both use PEEK for body sections
/// so reading bytes does not itself mark a message Seen. The capability filter removes
/// `OBJECTID`, Gmail, or `PREVIEW` fields the server has not advertised while preserving order.
///
/// ## Protocol context
///
/// RFC 3501 defines `FETCH` attributes and `BODY.PEEK`. RFC 8474 adds stable object IDs;
/// RFC 8970 adds server previews; Gmail's API guide defines its labels and numeric IDs.
/// These presets request data rather than promise that all fields will be populated:
/// the current Message component decoder, for example, does not retain `PREVIEW` values.
///
/// `BODY.PEEK` avoids implicitly setting the Seen flag; see
/// [RFC 3501, section 6.4.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.5).

extension [FetchAttribute] {

    /// Fetch complete, raw message data in one blob.

    public static let complete: Self =
        [
            .bodySection(peek: true, .complete, nil)
        ] + standard

    /// Fetch all message headers and body structure map.

    public static let header: Self =
        [
            .bodySection(peek: true, .header, nil),
            .bodyStructure(extensions: true)
        ] + standard

    /// Requests message metadata, extension identifiers, Gmail labels, and a lazy preview.
    ///
    /// Call `filtered(_:)` before sending to remove unsupported extension attributes.
    /// `PREVIEW` is requested here but is not currently retained by the message component decoder.

    public static let standard: Self = [
        .emailID,
        .envelope,
        .flags,
        .gmailLabels,
        .gmailMessageID,
        .gmailThreadID,
        .internalDate,
        .preview(lazy: true),
        .threadID,
        .uid
    ]

    /// - Warning: This method is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Removes `OBJECTID`, Gmail, and `PREVIEW` attributes when their capabilities are absent.
    ///
    /// - Parameter capabilities: The features advertised by the server.
    /// - Returns: Supported attributes in their original order.
    ///
    /// See [RFC 8474](https://www.rfc-editor.org/rfc/rfc8474.html),
    /// [RFC 8970](https://www.rfc-editor.org/rfc/rfc8970.html), and
    /// [Gmail IMAP extensions](https://developers.google.com/workspace/gmail/imap/imap-extensions).

    func filtered(_ capabilities: Set<Capability>) -> Self {
        filter { attribute in
            switch attribute {
            case .emailID, .threadID: capabilities.contains(.objectID)
            case .gmailLabels, .gmailMessageID, .gmailThreadID: capabilities.contains(.gmailExtensions)
            case .preview: capabilities.contains(.preview)
            default: true
            }
        }
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Extensions-FetchAttribute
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
/// C: A001 FETCH 2 (UID FLAGS)
/// S: * 2 FETCH (UID 101 FLAGS (\Seen))
/// S: A001 OK FETCH completed
/// ```
///
///
/// ### Reading the syntax
///
/// `FETCH` reads requested fields of messages in the selected mailbox (folder-like
/// server container). `BODY.PEEK[HEADER]` asks for just headers; `BODY.PEEK[]` asks for the
/// entire message. PEEK avoids marking it read merely by retrieving those bytes.
/// Square brackets select a body section; `BODYSTRUCTURE` describes MIME part layout.
///
/// In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `2` is the current message position and `UID`
/// `101`
/// is its stable identifier within the mailbox/`UIDVALIDITY`. Parentheses group fields
/// and the nested flag list; `\Seen` means read. Positions can shift after removals.
/// `ENVELOPE` means header metadata; `INTERNALDATE` means the server-maintained date.
/// `EMAILID`/`THREADID` are `OBJECTID` values; Gmail IDs/labels and `PREVIEW` need their own
/// advertised features. These request names describe what to fetch, not existing values.
///
/// In the server snippet below, the leading * marks an untagged data response,
/// not a wildcard or a success status. There is no completion tag in that excerpt.
///
/// ### Results and implementation notes
///
/// Illustrative input and mapping; server text and identifiers can vary.
///
/// Preset header -> `BODY.PEEK[HEADER]` plus `BODYSTRUCTURE` and standard metadata.
/// Preset complete -> `BODY.PEEK[]` plus standard metadata; PEEK avoids changing Seen.
///
/// Capability set without extensions -> standard keeps `ENVELOPE`, `FLAGS`, `INTERNALDATE`,
/// and `UID`, and drops `EMAILID`, `THREADID`, Gmail IDs/labels, and `PREVIEW`.
/// With `OBJECTID` -> `EMAILID` and `THREADID` also remain.
/// With `X-GM-EXT-1` -> `X-GM-LABELS`, `X-GM-MSGID`, and `X-GM-THRID` also remain.
/// With `PREVIEW` -> the lazy preview request remains, though Message does not store it.
///
/// Example data response: `* 2 FETCH (UID 101 FLAGS (\Seen))`
/// FetchHandler produces a Message at key `2` with uid `101` and the Seen flag.
/// A requested field absent from a response does not become a synthetic field value.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
