# IMAPError walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with IMAPError.

## Code connection

This walkthrough documents ``IMAPError`` in `Core/Sources/IMAP/Enums/IMAPError.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
S: A001 NO Permission denied
```


### Reading the syntax

`A001` `NO` Permission denied is a failed server completion: `A001` matches the request's
tag, `NO` means the operation was refused, and Permission denied is human-readable
explanation. The originating request is not shown, so this line alone does not say
which mailbox (folder-like server container) or message was involved.

Other examples below are Swift/local failures rather than wire messages. A capability
such as `IDLE` advertises an optional operation, not a folder or login credential.
The timeout's `60` is seconds, not a message position, `UID`, or server response code.
Brackets around a response code, when present, mark structured diagnostic metadata.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative inputs and current mappings; identifiers and server text may vary.

A payload-producing handler can create commandFailed(`"Permission denied"`);
the outer execute method currently replaces that with a command-level failure text.

Missing active channel -> notConnected before a command is sent.
Missing advertised `IDLE` token -> capabilityNotSupported when idle() checks support.
A scheduled timeout constructs timedOut(seconds: `60`), but execute can wrap the failure
before it reaches the caller. Not every public case is emitted by every operation.

IMAPError(existingIMAPError) preserves its case; an unrelated Error becomes underlying.
Equality compares description strings, so equal descriptions do not establish that
two underlying failures have the same identity or diagnostics.

## References

- [RFC 3501, section 7.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-7.1)
- [RFC 5530](https://www.rfc-editor.org/rfc/rfc5530.html)
