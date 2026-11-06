# SequenceNumber walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with SequenceNumber.

## Code connection

This walkthrough documents ``SequenceNumber``, ``SequenceSet`` in `Core/Sources/IMAP/Extensions/SequenceNumber.swift`. Read the declaration-attached usage, API contracts, and access notices on those symbol pages, including in Documentation Preview. Return to <doc:IMAP> for the source-folder index and access inventories.

## Walkthrough

### Examples in context

These are independent exchanges or response excerpts. Alternative replies are not successive completions of one request. `C:` and `S:` label direction and are not wire bytes.

#### Example 1

```imap
S: * 2 FETCH (UID 101 FLAGS (\Seen))
```

#### Example 2

```imap
S: * 2 EXPUNGE
```


### Reading the syntax

`FETCH` responses describe messages in the selected mailbox, the server container
usually shown as a folder. In * `2` `FETCH` (`UID` `101` `FLAGS` (`\Seen`)), `2` is its current
one-based position, `101` is the mailbox `UID`, and `\Seen` means read. Parentheses group
requested/returned fields and the nested flag list. A `UID` survives position shifts
while the same mailbox's `UIDVALIDITY` remains valid.

`2` `EXPUNGE` reports removal of position `2`; higher positions then move down by one.
For commands, `2:3` includes positions `2` and `3`; `2:5` includes `2`, `3`, `4`, and `5`. A colon
forms an inclusive range, while `2,5` picks only `2` and `5`. A single `2` picks just position `2`.
Within a sequence set * denotes the highest current position; that differs from a
leading * introducing an untagged server response or * inside a `LIST` name pattern.

Wire notation: `C:` marks client output and `S:` marks server output; these labels
are explanatory, not transmitted. `A001`/`A002`/etc. are arbitrary client-chosen tags
echoed in completion replies, not account IDs or message numbers. A tagged `OK`
confirms completion; `NO` refuses the operation; `BAD` reports an invalid/unsupported
command or arguments. Text after the status explains it in the server's own words.
A leading `*` is an untagged data/update marker, not success or a wildcard there.

### Results and implementation notes

Illustrative input and mapping; server text and identifiers can vary.

Sequence number: `2`. `UID`: `101`. These identify position and stable mailbox identity
respectively, and are not interchangeable even when their numeric values happen to match.

The old position `2` is removed. The message formerly at `3` is now at `2`.
SequenceSet(position `2`) represents only that current position, not positions `2` onward.
Formatting a SequenceNumber forwards its NIOIMAP debugDescription.

## References

- [RFC 3501, section 2.3.1.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-2.3.1.2)
