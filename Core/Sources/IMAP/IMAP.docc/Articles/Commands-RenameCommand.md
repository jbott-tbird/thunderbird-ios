# RenameCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with RenameCommand.

## Code connection

This walkthrough documents ``RenameCommand`` in `Core/Sources/IMAP/Commands/RenameCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 RENAME "Projects" "Work/Projects"
S: A001 OK RENAME completed
```

#### Example 2

```imap
C: A001 RENAME "Projects" "Work/Projects"
S: A001 NO Destination already exists
```


### Reading the syntax

`RENAME` has an old mailbox name and a new mailbox name. Mailbox is the protocol term
for a server message container that the UI usually calls a folder. `"Projects"` is the
old name; `"Work/Projects"` is the desired new name. Quotes delimit each name.
If this server's hierarchy delimiter is /, Work/Projects means Projects under Work;
a slash is not universally the separator, and should not be guessed from this example.

This changes a mailbox name/path, not a message subject or the selected mailbox by
position. `OK` confirms completion; `NO` Destination already exists means the server
refused because the new name conflicts. Neither response returns the updated folder tree.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Rename Projects to Work/Projects; if / is the server delimiter, place it
under Work.

Result: Void. The wrapper does not return a replacement Mailbox or rewrite cached
paths; refresh server mailbox information after the rename.

Result: failure rather than an automatically merged destination mailbox.

## References

- [RFC 3501, section 6.3.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.5)
