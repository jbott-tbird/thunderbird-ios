# DeleteCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with DeleteCommand.

## Code connection

This walkthrough documents ``DeleteCommand`` in `Core/Sources/IMAP/Commands/DeleteCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 DELETE "Old Projects"
S: A001 OK DELETE completed
```

#### Example 2

```imap
C: A001 DELETE "Old Projects"
S: A001 NO Mailbox cannot be deleted
```


### Reading the syntax

`DELETE "Old Projects"` asks to remove the mailbox named Old Projects. Mailboxes are
server-side message containers typically displayed as folders, not email accounts.
The quotes make the two words one name; the space is part of the name, quotes are not.
The target is explicit, rather than inferred from the currently selected mailbox.

`OK` means the server completed deletion. This operation concerns the mailbox itself,
not merely a `\Deleted` flag on one message. Subscription entries may remain. `NO` says
the server refused deletion; the following words describe its reason. These examples
are separate possible outcomes, not two responses to one completed command.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Delete the mailbox/folder whose single name is Old Projects, including its
space.

Result: Void. Refresh `LIST` to obtain the current mailbox hierarchy.
A separate subscription entry may still exist; `DELETE` is not `UNSUBSCRIBE`.

Result: failure. This is unrelated to marking individual messages Deleted.

## References

- [RFC 3501, section 6.3.4](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.4)
