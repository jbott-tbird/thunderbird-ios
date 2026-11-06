// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import Foundation
import MIME
import NIOIMAPCore

/// ## Swift usage
///
/// ```swift
/// let date = InternetMessageDate(Date(timeIntervalSince1970: 0), timeZone: .gmt)
/// let headerText = date.description
/// ```
///
/// Pair an instant with its display zone. This is sender-header date metadata, distinct from the
/// server-maintained INTERNALDATE.
///
/// ## Purpose
///
/// A parsed message-header date paired with its display time zone.
///
/// ## Overview
///
/// Use this when presenting or reformatting the date supplied by a message's Date
/// header. Foundation Date records the instant; the separately stored TimeZone controls
/// the zone used when rendering it. Parsing delegates the instant to the MIME date
/// formatter and extracts a zone through this file's helper.
///
/// ## Protocol context
///
/// RFC 5322 section 3.3 describes header date/time syntax and numeric zone offsets.
/// This is sender-provided metadata and can differ from the IMAP `INTERNALDATE`. The
/// stored zone reflects this implementation's extraction rules; it does not preserve
/// the original header spelling or all RFC date comments.
///
/// This represents a message Date header rather than the server-maintained `INTERNALDATE`.
/// See [RFC 5322, section 3.3](https://www.rfc-editor.org/rfc/rfc5322.html#section-3.3).

public struct InternetMessageDate: CustomStringConvertible, Equatable, Sendable {
    /// The absolute instant parsed from the message header.

    public let date: Date

    /// The time zone used to display or reformat the header date.

    public let timeZone: TimeZone

    /// Creates a message date with a display time zone.
    ///
    /// - Parameters:
    ///   - date: The absolute instant represented by the header.
    ///   - timeZone: The zone used for formatting; defaults to the current zone.

    public init(_ date: Date, timeZone: TimeZone = .current) {
        self.date = date
        self.timeZone = timeZone
    }

    /// - Warning: This initializer is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
    ///
    /// Parses an optional NIOIMAP message-header date.
    ///
    /// - Parameter internetMessageDate: The server-provided Date header value.
    /// - Throws: `MIMEError.dateNotDecoded` when absent or undecodable, or a formatter error.

    init(internetMessageDate: NIOIMAPCore.InternetMessageDate?) throws {
        guard let internetMessageDate else {
            throw MIMEError.dateNotDecoded("nil")
        }
        self = try RFC822DateFormatter().internetMessageDate(from: String(internetMessageDate))
    }

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String { RFC822DateFormatter().string(from: self) }
}

// MARK: - Extensions

// MARK: Date Formatter Extension
/// ## Swift usage
///
/// ```swift
/// let formatter = RFC822DateFormatter()
/// let date = try formatter.internetMessageDate(from: "Tue, 03 Nov 2026 12:30:00 +0000")
/// let text = formatter.string(from: date)
/// ```
///
/// In a throwing context, parse the instant and extract its zone, then format the paired value. The
/// helper’s zone extraction limitations still apply.
///
/// ## Purpose
///
/// Formats and parses message-header dates while retaining a display time zone.
///
/// ## Overview
///
/// Use these adapters when crossing between MIME's date formatter and the domain
/// InternetMessageDate pair. Parsing must succeed both for the instant and for the
/// zone; formatting passes the stored zone explicitly rather than choosing the device
/// zone at that point.
///
/// ## Protocol context
///
/// RFC 5322 supersedes the older RFC 822 message format named by this formatter type.
/// This adapter does not add a complete grammar parser: the underlying formatter and
/// TimeZone helper determine which date strings are accepted.

extension RFC822DateFormatter {
    /// Formats a message date using its stored time zone.
    ///
    /// - Parameter internetMessageDate: The date and zone to render.
    /// - Returns: The formatted header date.

    public func string(from internetMessageDate: InternetMessageDate) -> String {
        string(from: internetMessageDate.date, internetMessageDate.timeZone)
    }

    /// Parses a header date and extracts its time zone.
    ///
    /// - Parameter string: The message-header date text.
    /// - Returns: The parsed instant and extracted zone.
    /// - Throws: A date formatter error or `MIMEError.dateNotDecoded` if the zone cannot be decoded.

    public func internetMessageDate(from string: String) throws -> InternetMessageDate {
        let date: Date = try self.date(from: string)
        let timeZone: TimeZone = try TimeZone(internetMessageDate: string)
        return InternetMessageDate(date, timeZone: timeZone)
    }
}

// MARK: TimeZone Extension
/// - Warning: This extension is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let zone = try TimeZone(internetMessageDate: "Tue, 03 Nov 2026 12:30:00 +0000")
/// let offsetSeconds = zone.secondsFromGMT()
/// ```
///
/// Inside the IMAP module and a throwing context, extract the trailing GMT zone. The current numeric
/// conversion is only correct for whole-hour offsets; this is not a complete date parser.
///
/// ## Purpose
///
/// Extracts a trailing numeric offset or time-zone abbreviation from a header date.
///
/// ## Overview
///
/// Use this to attach a display zone after the underlying date formatter has parsed
/// the instant. It spaces signs, removes parentheses, and takes the last space-separated
/// token, preferring a trailing abbreviation over an earlier numeric offset.
///
/// ## Protocol context
///
/// RFC 5322 expresses numeric zones as signed HHMM, whose hours and minutes must be
/// converted separately. This helper instead multiplies the integer by 36: whole-hour
/// offsets work, while half-hour/quarter-hour offsets yield incorrect zone values.
/// Trailing whitespace or unrecognized tokens can also make extraction fail.
///
/// This helper is a permissive parser rather than a complete RFC 5322 zone parser.

extension TimeZone {

    /// Creates a zone from the last token after normalizing signs and parentheses.
    ///
    /// - Parameter string: A header date with a trailing offset or abbreviation.
    /// - Throws: `MIMEError.dateNotDecoded` if the extracted token cannot form a time zone.
    ///
    /// Numeric tokens are converted by multiplying the parsed integer by 36. This matches
    /// whole-hour HH00 offsets but does not correctly convert offsets with nonzero minutes.
    /// A trailing parenthesized abbreviation takes precedence over the numeric offset.

    init(internetMessageDate string: String) throws {
        let string: String =
            string
            .replacingOccurrences(of: "+", with: " +")
            .replacingOccurrences(of: "-", with: " -")
            .replacingOccurrences(of: "(", with: " ")
            .replacingOccurrences(of: ")", with: "")
            .components(separatedBy: " ")
            .last!
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if string.hasPrefix("+") || string.hasPrefix("-"),
            let offset: Int = Int(string),
            let timeZone: Self = Self(secondsFromGMT: offset * 36)
        {
            self = timeZone  // Time zone from GMT offset; examples: -0800, +0000
        } else if let timeZone: Self = Self(abbreviation: string) {
            self = timeZone  // Time zone from 3-character abbreviation; examples: PDT, GMT
        } else {
            throw MIMEError.dateNotDecoded(string)
        }
    }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Models-InternetMessageDate
/// }
///
/// ## Walkthrough
///
/// ### Examples in context
///
/// The following is the concrete input or protocol illustration discussed below; configuration and
/// buffer examples are not complete IMAP conversations.
///
/// ```text
/// Date: Tue, 03 Nov 2026 12:30:00 +0000
/// ```
///
///
/// ### Reading the syntax
///
/// These examples are values from a message's Date header rather than IMAP commands.
/// Tue names the weekday, `03` the day, Nov the month, `2026` the year, and `12:30:00` the
/// `24`-hour local time. A numeric +HHMM zone gives hours/minutes east of GMT; a minus
/// sign gives time west of GMT. `+0000` is GMT, `+0200` is two hours ahead, and `+0530` is
/// five hours thirty minutes ahead. Parenthesized UTC is a trailing textual comment.
///
/// This header date belongs to the message, not to the selected mailbox/folder's state.
/// `INTERNALDATE` is a separately fetched server-maintained date. The multiplication
/// examples below show a conversion bug in the helper, not a different IMAP zone syntax.
///
/// ### Results and implementation notes
///
/// Illustrative inputs and current mappings; identifiers and server text may vary.
///
/// Header text: `Tue, 03 Nov 2026 12:30:00 +0000`
/// Mapping: the MIME formatter parses the instant and the helper extracts a GMT zone.
/// Formatting uses the stored zone; it need not preserve the input's exact punctuation.
///
/// Zone token `+0200` -> `200` * `36` = `7200` seconds (correct for two whole hours).
/// Zone token `+0530` -> `530` * `36` = `19080` seconds; correct HHMM conversion would be `19800`.
/// The latter illustrates the current helper's offset limitation, not a valid conversion.
///
/// Trailing `+0000` (UTC) -> the final token UTC is used for the display zone.
/// Unknown final token -> MIMEError.dateNotDecoded; no InternetMessageDate is returned.
/// The Date header can differ from the server's separately fetched `INTERNALDATE`.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
