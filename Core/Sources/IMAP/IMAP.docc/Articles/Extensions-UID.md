# UID walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with UID.

## Code connection

This walkthrough documents ``UID``, ``UIDSet`` in `Core/Sources/IMAP/Extensions/UID.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
S: * OK [UIDVALIDITY 777] UIDs valid
S: * 2 FETCH (UID 101 FLAGS (\Seen))
```


### Reading the syntax

A mailbox is a server message container, usually displayed as a folder. `SELECT`
opens one as the working mailbox before position/UID-based operations. `UIDVALIDITY`
`777` is that mailbox's identifier-generation marker, not a `UID` assigned to a message.

In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `2` is current position, `101` is `UID`, and `\Seen`
means read. Parentheses group fields/flags. A position can shift after an expunge;
cache a `UID` together with mailbox identity and `UIDVALIDITY` instead. A changed
`UIDVALIDITY` means the old `UID` association must be reconsidered.
`UID` ranges such as `101:105` include existing UIDs between those endpoints, with possible
gaps; they do not select positions `101` through `105`. `UID COPY` copies to a named
destination mailbox, where the copy can receive a different `UID`, such as `501`.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative input and mapping; server text and identifiers can vary.

Cache association: this mailbox + `UIDVALIDITY` `777` + `UID` `101`.
An expunge of another message can change position `2` while `UID` `101` stays the same.

After `UIDVALIDITY` changes to `888`, an old cached `UID` `101` is no longer sufficient
to identify the same message. Re-establish the mailbox cache under the new validity.
UIDSet(`UID` `101`) denotes only `101`; it is not sequence position `101`.
`UID COPY` can create a new destination `UID`, such as `501`, for that message.

## References

- [RFC 3501, section 2.3.1.1](https://www.rfc-editor.org/rfc/rfc3501.html#section-2.3.1.1)
