// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import Foundation
import MIME
import NIOIMAPCore

/// - Warning: This struct is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let formatter = ServerMessageDateFormatter()
/// let date = try formatter.date(from: "03-Nov-2026 12:30:00 +0000")
/// let text = formatter.string(from: date)
/// ```
///
/// Inside the IMAP module and a throwing context, parse and format a GMT server date. Positive nonzero
/// offsets are discarded by the current parser; do not use this example as evidence of arbitrary-offset
///
/// ## Purpose
///
/// Formats IMAP server dates in GMT and parses the date forms supported by this helper.
///
/// ## Overview
///
/// Use this at the boundary between NIOIMAP ServerMessageDate values and Foundation
/// Date values, such as decoding a fetched `INTERNALDATE`. Output uses a fixed GMT offset
/// and a day-month-name-year pattern; the optional quotes belong to the surrounding
/// protocol syntax rather than to the returned formatted string.
///
/// ## Protocol context
///
/// RFC 3501's date-time grammar includes a numeric timezone offset and is used for
/// server-maintained message dates. This helper only implements a limited parsing path:
/// it drops positive offsets instead of applying them, and negative offsets can fail.
/// It must not be assumed to normalize every valid IMAP date-time.
///
/// See the date-time grammar in [RFC 3501, section
/// 9](https://www.rfc-editor.org/rfc/rfc3501.html#section-9).

struct ServerMessageDateFormatter {
    /// The date pattern followed by the fixed +0000 offset.

    var dateFormat: String { "\(formatter.dateFormat!) \(String.serverMessageDate.offset)" }

    /// Formats an instant as a quoted-date-compatible value with a +0000 offset.
    ///
    /// - Parameter date: The absolute instant to format.
    /// - Returns: The unquoted date and time followed by `+0000`.

    func string(from date: Date) -> String {
        "\(formatter.string(from: date)) \(String.serverMessageDate.offset)"
    }

    /// Parses the date portion after removing quotes and a positive offset suffix.
    ///
    /// - Parameter string: The server date text.
    /// - Returns: The parsed date interpreted in GMT.
    /// - Throws: `MIMEError.dateNotDecoded` if the remaining text cannot be parsed.
    ///
    /// Positive offsets are discarded rather than applied. Negative offsets are not stripped
    /// and can fail parsing; this helper does not normalize arbitrary server offsets.

    func date(from string: String) throws -> Date {
        let string: String =
            string
            .components(separatedBy: "+")[0]
            .replacingOccurrences(of: "\"", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let date: Date = formatter.date(from: string) else {
            throw MIMEError.dateNotDecoded(string)
        }
        return date
    }

    /// Creates the underlying Foundation formatter using the server date pattern and GMT.

    init() {
        formatter = DateFormatter()
        formatter.dateFormat = .serverMessageDate.format
        formatter.timeZone = .gmt
    }

    /// - Warning: This property is private. It is part of the IMAP implementation and can be used only within the enclosing type and its extensions in the same Swift file.
    ///
    /// The underlying GMT-based Foundation date formatter.

    private let formatter: DateFormatter
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let date = try Date(serverMessageDate: "03-Nov-2026 12:30:00 +0000")
/// let text = date.serverMessageDateFormat()
/// ```
///
/// Inside the IMAP module and a throwing context, use the Foundation convenience adapter. It shares
/// ServerMessageDateFormatter’s parsing limitations.
///
/// ## Purpose
///
/// Bridges Foundation dates and NIOIMAP server date values through the shared formatter.
///
/// ## Overview
///
/// Use these conveniences to format a Foundation instant or decode an NIO server date
/// without repeating formatter setup. The typed initializer routes through the NIO date's
/// debug representation, then through the same text parser, so both input paths share
/// its GMT interpretation and offset limitations.
///
/// ## Protocol context
///
/// RFC 3501 `INTERNALDATE` describes the server's message date, distinct from the sender's
/// Date header represented by InternetMessageDate.

extension Date {
    /// Formats this instant using the server date helper.
    ///
    /// - Returns: An unquoted IMAP date-time string with a +0000 offset.

    func serverMessageDateFormat() -> String {
        ServerMessageDateFormatter().string(from: self)
    }

    /// Parses the debug representation of an NIOIMAP server date.
    ///
    /// - Parameter serverMessageDate: The protocol date value.
    /// - Throws: `MIMEError.dateNotDecoded` if the helper cannot parse the representation.

    init(serverMessageDate: ServerMessageDate) throws {
        self = try Self(serverMessageDate: serverMessageDate.debugDescription)
    }

    /// Parses server date text using the GMT-based helper.
    ///
    /// - Parameter string: The date-time text.
    /// - Throws: `MIMEError.dateNotDecoded` if parsing fails.

    init(serverMessageDate string: String) throws {
        self = try ServerMessageDateFormatter().date(from: string)
    }
}

/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let configuration = String.serverMessageDate
/// let pattern = configuration.format
/// let suffix = configuration.offset
/// ```
///
/// Inside the IMAP module, read the shared Foundation formatting pattern and fixed GMT suffix. These
/// are configuration values, not server-discovered settings.
///
/// ## Purpose
///
/// Defines the date pattern and fixed GMT offset used for server date formatting.
///
/// ## Overview
///
/// Use this tuple when configuring the server-date formatter so parsing and output use
/// the same pattern and explicit +0000 suffix. It is a local formatting convention, not
/// a server capability, detected timezone, or implementation of every IMAP date form.
/// The month-name layout corresponds to RFC 3501's date-time grammar.

extension String {
    /// The IMAP date pattern and fixed +0000 offset used by this helper.

    static var serverMessageDate: (format: Self, offset: Self) { ("dd-MMM-yyyy HH:mm:ss", "+0000") }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Helpers-ServerMessageDateFormatter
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
/// "03-Nov-2026 12:30:00 +0000"
/// ```
///
///
/// ### Reading the syntax
///
/// These are date values inside IMAP data, not full client commands. The surrounding
/// quotes delimit one protocol string. In `03`-Nov`-2026` `12:30:00` `+0000`, `03` is the day,
/// Nov the month, `2026` the year, `12:30:00` the `24`-hour time, and `+0000` the numeric zone.
/// `+0200` means local time two hours ahead of GMT, so `12:30` there is `10:30` GMT.
///
/// `INTERNALDATE` is the server-maintained date of a message in a mailbox (folder-like
/// container); the message header's Date is a different value. The examples compare
/// what the protocol time means with this helper's actual conversion limitation.
/// The Swift formatter pattern is configuration text, not a command sent to the server.
///
/// ### Results and implementation notes
///
/// Illustrative input and mapping; server text and identifiers can vary.
///
/// These month-name examples assume an English formatter locale; the helper does not
/// explicitly fix its locale.
///
/// Input server text: `"03-Nov-2026 12:30:00 +0000"`
/// Result: a Foundation Date interpreted as `2026-11-03` at `12:30:00` GMT.
/// Formatting that instant returns `03`-Nov`-2026` `12:30:00` `+0000` without outer quotes.
///
/// Input: `"03-Nov-2026 12:30:00 +0200"`
/// Protocol meaning: `10:30` GMT. Current helper drops `+0200` and interprets `12:30` GMT;
/// this illustrates a parser limitation, not a correct offset conversion.
///
/// Input: not-a-date
/// Result: MIMEError.dateNotDecoded after normalization; no Date is returned.
/// The String.serverMessageDate tuple is a pattern and suffix, not fetched server data.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
