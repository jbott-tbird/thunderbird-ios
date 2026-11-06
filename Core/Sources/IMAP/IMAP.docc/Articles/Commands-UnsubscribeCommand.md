# UnsubscribeCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with UnsubscribeCommand.

## Code connection

This walkthrough documents ``UnsubscribeCommand`` in `Core/Sources/IMAP/Commands/UnsubscribeCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 UNSUBSCRIBE "Projects"
S: A001 OK UNSUBSCRIBE completed
```

#### Example 2

```imap
C: A001 UNSUBSCRIBE "Projects"
S: A001 NO Subscription update refused
```


### Reading the syntax

`UNSUBSCRIBE "Projects"` removes the name Projects from the server's subscription
list. Mailboxes are folder-like containers; unsubscribing can hide one from a client's
subscribed-folder view while leaving the mailbox and its messages on the server.
The quoted argument is a mailbox name, not a sender address or mailing-list subscription.

The command names its target explicitly rather than using the current selection.
`OK` confirms the subscription change; `NO` means it was refused. Neither outcome implies
that `DELETE` was sent or that any message was expunged.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Remove Projects from the subscription list while keeping the mailbox and
messages.

Result: Void. Projects and its messages still exist; the subscription is removed.
Refresh a subscription-aware `LIST` to display updated subscription information.

Result: failure; this is not a mailbox-deletion operation.

## References

- [RFC 3501, section 6.3.7](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.7)
