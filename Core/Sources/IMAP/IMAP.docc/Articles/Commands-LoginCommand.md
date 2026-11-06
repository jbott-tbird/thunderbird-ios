# LoginCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with LoginCommand.

## Code connection

This walkthrough documents ``LoginCommand`` in `Core/Sources/IMAP/Commands/LoginCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 LOGIN "demo" "fictional-password"
S: A001 OK [CAPABILITY IMAP4rev1 IDLE] Logged in
```

#### Example 2

```imap
C: A001 LOGIN "demo" "fictional-password"
S: A001 NO Invalid credentials
```


### Reading the syntax

`LOGIN` takes username then password. `"demo"` and `"fictional-password"` are quoted
string arguments; quotes delimit them and allow spaces without becoming part of the
credential. This is an example of authentication over TLS, not real account data.

`OK` means the login succeeded. [`CAPABILITY` `IMAP4rev1` `IDLE`] is a bracketed response
code advertising features, not a folder list or message data. `NO` Invalid credentials
means the login was refused. Login changes session authentication, not the working
mailbox; a mailbox (the folder-like message container) is selected later.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Log in as demo using the fictional password; the two quoted strings are the
login arguments.

Protocol meaning: authentication succeeded and the `OK` code advertises capabilities.
Current handler result: an empty array, because it reads untagged capability lists
rather than the bracketed `CAPABILITY` code. Existing cached capabilities are retained.

Result: a failed command; no capability array is returned.

## References

- [RFC 3501, section 6.2.3](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.2.3)
