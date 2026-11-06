# IMAPCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with IMAPCommand.

## Code connection

This walkthrough documents ``IMAPCommand``, ``IMAPCommandHandler`` in `Core/Sources/IMAP/Commands/IMAPCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 CAPABILITY
S: * CAPABILITY IMAP4rev1 IDLE
S: A001 OK CAPABILITY completed
```

#### Example 2

```imap
S: A002 NO [CLIENTBUG] Invalid client argument
```


### Reading the syntax

`CAPABILITY` is an argument-free request for feature tokens; `IMAP4rev1` and `IDLE` name
features, not mailboxes or messages. A mailbox is a server container usually shown
as a folder, and this discovery request does not require a selected mailbox.

`A002` `NO` `[CLIENTBUG]` Invalid client argument is a failed completion for tag `A002`.
`NO` means the operation was refused; `[CLIENTBUG]` is a structured diagnostic code;
Invalid client argument is explanatory prose. The tag associates the reply with a
request even though that separate request is not shown in this excerpt.
A channel error is a local networking/parser event, not a server line beginning `S:`.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative inputs and current mappings; server text and identifiers may vary.

Plain English: Ask for supported feature tokens; this command has no arguments and selects
no folder.
A typed CapabilityCommand chooses CapabilityHandler, whose promise yields two tokens.
The untagged record carries data; the tagged record supplies completion.

TaggedResponse.State.responseText exposes the code and text, and response.clientBug
returns Invalid client argument. The code is not a capability or a message field.
An untagged response does not produce a value from the current clientBug extractor.

A channel decoding error triggers errorCaught: fail promise, remove handler, forward error.
The shared Void handler accepts tagged `OK` but rejects an untagged `EXPUNGE` payload;
Result == Void does not imply that every response of the command is supported.

## References

- [RFC 5530, section 3](https://www.rfc-editor.org/rfc/rfc5530.html#section-3)
- [SwiftNIO](https://github.com/apple/swift-nio)
