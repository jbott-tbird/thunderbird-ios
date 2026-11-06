# CreateCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with CreateCommand.

## Code connection

This walkthrough documents ``CreateCommand`` in `Core/Sources/IMAP/Commands/CreateCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 CREATE "Projects"
S: A001 OK CREATE completed
```

#### Example 2

```imap
C: A001 CREATE "Projects"
S: A001 NO Mailbox already exists
```


### Reading the syntax

`CREATE "Projects"` asks the server to create a mailbox named Projects. A mailbox is
IMAP's message container, normally presented as a folder in an email app; it is not
a new email account. The quotes delimit one name and permit spaces when needed.
This command names its target explicitly and does not depend on a selected mailbox.

`OK` means the create operation completed. It does not select the mailbox or subscribe
to it. A hierarchy name such as `"Work/Projects"` uses / as a separator only if that
server advertises / as its hierarchy delimiter; another server may use a dot.
`NO` Mailbox already exists means creation was refused because that name already exists.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Create the mailbox/folder named Projects; this does not open or subscribe to
it.

Result: Void. A later `LIST` obtains the new mailbox's attributes and delimiter;
`CREATE` itself returns neither a Mailbox value nor a subscription preference.

Result: command failure with no local mailbox object created by this wrapper.

## References

- [RFC 3501, section 6.3.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.3.3)
