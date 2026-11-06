# SubscribeCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with SubscribeCommand.

## Code connection

This walkthrough documents ``SubscribeCommand`` in `Core/Sources/IMAP/Commands/SubscribeCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 SUBSCRIBE "Projects"
S: A001 OK SUBSCRIBE completed
```

#### Example 2

```imap
C: A001 SUBSCRIBE "Projects"
S: A001 NO Subscription not permitted
```


### Reading the syntax

`SUBSCRIBE "Projects"` adds the mailbox name Projects to the account's server-side
subscription list. A mailbox is the folder-like message container. Subscription is
a folder-visibility preference used by clients, not a paid subscription or new login.
Quotes delimit the single name and allow names with spaces; they are not part of it.

The target is named explicitly, so selecting a mailbox first is not what determines
the subscription target. `OK` means the subscription request completed; it does not
fetch messages or create/select the mailbox. `NO` says the preference change was refused.
`LIST` ... `RETURN` (`SUBSCRIBED`) can later report the subscription attribute.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Add Projects to the server's folder subscription list without fetching its
messages.

Result: Void. A later `LIST` with `RETURN` (`SUBSCRIBED`) can report the subscription
attribute. No messages or mailbox status are returned by this operation.

Result: failure; the wrapper does not change local folder visibility itself.

## References

- [RFC 3501, section 6.3.6](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.6)
