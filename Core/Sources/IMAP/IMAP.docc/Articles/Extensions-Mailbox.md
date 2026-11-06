# Mailbox walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with Mailbox.

## Code connection

This walkthrough documents ``Mailbox`` in `Core/Sources/IMAP/Extensions/Mailbox.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
S: * LIST (\HasNoChildren) "/" "Work/Projects"
```

#### Example 2

```imap
S: * LIST (\Noselect) "." "Work"
```


### Reading the syntax

`LIST` describes mailboxes, the server message containers usually displayed as folders.
In * `LIST` (`\HasNoChildren`) `"/"` `"Work/Projects"`, parentheses hold mailbox attributes,
/ is the hierarchy separator, and Work/Projects is the full name. Quotes delimit
each string. With this separator, Projects is under Work. A dot-delimited server
would use Work.Projects instead; paths must follow the advertised separator.

`\HasNoChildren` says there are no subordinate mailboxes. `\Noselect` marks a hierarchy
node that cannot itself be opened for messages. These are mailbox attributes, not
message flags. A `NIL` separator means no hierarchy, so slash-containing text can be
a single unsplit name. `LIST` discovers names; `SELECT` opens one as the working mailbox.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative input and mapping; server text and identifiers can vary.

Mailbox path: full name Work/Projects, separator /, lastPathComponent Projects.
Attributes describe the folder; no message counts are implied by this `LIST` record.

A hierarchy node may be listed even when it cannot be selected for message access.

Name Work.Projects with separator . -> lastPathComponent Projects.
Name Work/Projects with separator nil -> lastPathComponent Work/Projects.
MailboxName(`"INBOX"`) stores `UTF-8` bytes and describes them as INBOX.
Invalid `UTF-8` bytes -> empty description; modified UTF-`7` is not decoded by this helper.

## References

- [RFC 3501, section 7.2.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-7.2.2)
