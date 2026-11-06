// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at http://mozilla.org/MPL/2.0/

import NIOCore
import OSLog

/// - Warning: This class is not public. It is part of the internal implementation of the IMAP module and can be used only within that module.
///
/// ## Swift usage
///
/// ```swift
/// let logger = Logger(subsystem: "net.thunderbird", category: "IMAP bytes")
/// let handler = LoggingHandler(logger)
/// ```
///
/// Inside the IMAP module, construct the optional debug byte logger before installing it at the
/// intended pipeline position. It currently is not enabled in the bootstrap; construction alone does
/// not intercept any bytes.
///
/// ## Purpose
///
/// Observes raw inbound and outbound bytes, logging them only in DEBUG builds.
///
/// ## Overview
///
/// Use this in a diagnostic pipeline when examining the bytes before IMAP decoding or
/// after encoding. It observes each inbound/outbound buffer and then forwards it with
/// the original write promise. It is currently commented out in the client bootstrap.
/// DEBUG controls whether logging code is included; a nil Logger also suppresses output.
///
/// This follows [SwiftNIO](https://github.com/apple/swift-nio) ChannelDuplexHandler callbacks rather
/// than an IMAP-specific
/// RFC parser. A logged buffer may contain part of a line or several lines, so one log
/// entry is not necessarily one command, response, or complete literal.
///
/// All bytes pass through unchanged.

final class LoggingHandler: ChannelDuplexHandler, @unchecked Sendable {
    /// The optional logging destination.

    let logger: Logger?

    /// Creates a byte logger.
    ///
    /// - Parameter logger: The log destination; `nil` disables output.

    init(_ logger: Logger? = nil) {
        self.logger = logger
    }

    // MARK: ChannelDuplexHandler
    /// The decoded inbound value accepted by this handler.

    typealias InboundIn = ByteBuffer

    /// The outbound byte buffer observed by this handler.

    typealias OutboundIn = ByteBuffer

    /// Logs outbound bytes in DEBUG builds and forwards the write.
    ///
    /// - Parameters:
    ///   - context: The context used to forward the write.
    ///   - data: The wrapped outbound byte buffer.
    ///   - promise: The optional promise forwarded with the write.

    func write(context: ChannelHandlerContext, data: NIOAny, promise: EventLoopPromise<Void>?) {
        #if DEBUG
        logger?.debug("\(self.unwrapOutboundIn(data).readableBytesView)")
        #endif
        context.write(data, promise: promise)  // Handler only observes; pass unmodified data to next handler
    }

    /// Logs inbound bytes in DEBUG builds and forwards the read.
    ///
    /// - Parameters:
    ///   - context: The context used to forward the read.
    ///   - data: The wrapped inbound byte buffer.

    func channelRead(context: ChannelHandlerContext, data: NIOAny) {
        #if DEBUG
        logger?.debug("\(self.unwrapInboundIn(data).readableBytesView)")
        #endif
        context.fireChannelRead(data)  // Pass unmodified data to next handler
    }
}

/// ## Swift usage
///
/// ```swift
/// let bytes = ByteBuffer(string: "INBOX").readableBytesView
/// let text = bytes.description
/// ```
///
/// Decode readable bytes as diagnostic UTF-8. Invalid sequences use replacement characters; this is not
/// IMAP or MIME parsing.
///
/// ## Purpose
///
/// Decodes readable bytes as UTF-8, replacing invalid sequences for diagnostic output.
///
/// ## Overview
///
/// Use this for diagnostic UTF-8 text in raw byte logs and header adapters. Decoding
/// replaces invalid byte sequences instead of throwing, allowing inspection of malformed
/// input. It does not parse response tags, IMAP strings, or literal boundaries.
///
/// SwiftNIO exposes readable byte views; the meaning of those bytes depends on the
/// pipeline stage. Binary body data is therefore not guaranteed to be useful display text.

extension ByteBufferView: @retroactive CustomStringConvertible {

    // MARK: CustomStringConvertible
    /// A readable representation for display and logging.

    public var description: String { String(decoding: self, as: UTF8.self) }
}

/// @Comment {
/// BEGIN GENERATED IMAP WALKTHROUGH: Handlers-LoggingHandler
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
/// Buffer 1: * 2 EX
/// Buffer 2: ISTS\r\n
/// Combined: * 2 EXISTS\r\n
/// ```
///
///
/// ### Reading the syntax
///
/// This example shows pieces of a server line, not separate commands. Joining * `2` EX
/// and ISTS plus CRLF yields * `2` EXISTS followed by a line ending. The leading * marks
/// an untagged update, `2` is the total message count here, and EXISTS names that count;
/// `2` is not a message `UID` or a request to open message `2`. CRLF means carriage return
/// then line feed, the pair of bytes used to end an IMAP line.
///
/// The update concerns the selected working mailbox, the server container typically
/// shown as a folder. INBOX is the special incoming mailbox name. ASCII/`UTF-8` name the
/// byte-to-text encodings in the display example, not additional IMAP commands.
///
/// ### Results and implementation notes
///
/// Illustrative input and mapping; server text and identifiers can vary.
///
/// Inbound buffer text: * `2` EX
/// Next inbound buffer: ISTS followed by CRLF
/// These may produce two log entries even though together they form one EXISTS response.
/// Forwarded bytes remain unchanged; this logger does not emit IdleEvent.status itself.
///
/// A readable byte view containing ASCII INBOX describes itself as INBOX.
/// Invalid `UTF-8` bytes are displayed with replacement characters; binary content is
/// not converted into MIME text. In a non-DEBUG build, the same buffers are forwarded
/// without the diagnostic logging statements.
///
/// @Comment {
/// END GENERATED IMAP WALKTHROUGH
/// }
