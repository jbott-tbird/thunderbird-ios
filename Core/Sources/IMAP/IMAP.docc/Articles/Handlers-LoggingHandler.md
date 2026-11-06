# LoggingHandler walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with LoggingHandler.

## Code connection

This walkthrough documents ``LoggingHandler`` in `Core/Sources/IMAP/Handlers/LoggingHandler.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

The following is the concrete input or protocol illustration discussed below; configuration and buffer examples are not complete IMAP conversations.

```text
Buffer 1: * 2 EX
Buffer 2: ISTS\r\n
Combined: * 2 EXISTS\r\n
```


### Reading the syntax

This example shows pieces of a server line, not separate commands. Joining * `2` EX
and ISTS plus CRLF yields * `2` EXISTS followed by a line ending. The leading * marks
an untagged update, `2` is the total message count here, and EXISTS names that count;
`2` is not a message `UID` or a request to open message `2`. CRLF means carriage return
then line feed, the pair of bytes used to end an IMAP line.

The update concerns the selected working mailbox, the server container typically
shown as a folder. INBOX is the special incoming mailbox name. ASCII/`UTF-8` name the
byte-to-text encodings in the display example, not additional IMAP commands.

### Results and implementation notes

Illustrative input and mapping; server text and identifiers can vary.

Inbound buffer text: * `2` EX
Next inbound buffer: ISTS followed by CRLF
These may produce two log entries even though together they form one EXISTS response.
Forwarded bytes remain unchanged; this logger does not emit IdleEvent.status itself.

A readable byte view containing ASCII INBOX describes itself as INBOX.
Invalid `UTF-8` bytes are displayed with replacement characters; binary content is
not converted into MIME text. In a non-DEBUG build, the same buffers are forwarded
without the diagnostic logging statements.

## References

- [SwiftNIO](https://github.com/apple/swift-nio)
