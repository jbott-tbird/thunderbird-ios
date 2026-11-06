# UIDFetchCommand walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with UIDFetchCommand.

## Code connection

This walkthrough documents ``UIDFetchCommand`` in `Core/Sources/IMAP/Commands/UIDFetchCommand.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
C: A001 UID FETCH 101:102 (UID FLAGS)
S: * 2 FETCH (UID 101 FLAGS (\Seen))
S: * 5 FETCH (UID 102 FLAGS ())
S: A001 OK UID FETCH completed
```

#### Example 2

```imap
C: A002 UID FETCH 999 (UID FLAGS)
S: A002 OK UID FETCH completed
```


### Reading the syntax

Assume a source mailbox (folder-like message container) was selected earlier.
`UID FETCH` reads data for mailbox identifiers, not current message positions.
`101:102` is an inclusive `UID` range containing UIDs `101` and `102` if they exist;
`UID` ranges can have gaps. `999` in the second example requests just `UID` `999`.
(`UID` `FLAGS`) asks for the `UID` and state markers, not message text or attachments.

In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `2` is current position and `101` is `UID`.
The second response's position `5` likewise does not mean `UID` `5`. `\Seen` means read;
`FLAGS` () explicitly means no flags. Positions shift after expunges; UIDs remain
stable for the same mailbox and `UIDVALIDITY`. `OK` with no `FETCH` data means none of
the requested UIDs produced a message, rather than a fabricated empty message.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative exchanges; `C:` and `S:` indicate direction and are not wire bytes.
Each exchange is independent; server wording and generated identifiers vary.

Plain English: Read `UID` and flags for existing UIDs `101` through `102` in the selected
mailbox.

Result keys: `2` and `5`. Their Message.uid values are `101` and `102` respectively.
The second message has an empty flag set, which differs from no returned message.

Plain English: Look up `UID` `999` and request its identifier/flags; no data is returned if it
does not exist.
Result: an empty dictionary when `UID` `999` no longer exists.

## References

- [RFC 3501, section 6.4.5](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.5)
- [RFC 3501, section 6.4.8](https://www.rfc-editor.org/rfc/rfc3501.html#section-6.4.8)
