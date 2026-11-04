# EmailAddress walkthrough

Read the concrete inputs, protocol syntax, and parsed results associated with EmailAddress.

## Code connection

This article accompanies ``Envelope`` and explains the implementation in `Core/Sources/IMAP/Extensions/EmailAddress.swift`.

For API contracts, see ``Envelope``. Return to <doc:IMAP> to browse the other IMAP walkthroughs.

## Walkthrough

### Examples in context

The following is the concrete input or protocol illustration discussed below; configuration and buffer examples are not complete IMAP conversations.

```imap
("Avery" NIL "avery" "example.test")
```


### Reading the syntax

The parenthesized address tuple is part of an `ENVELOPE` response, not an IMAP command.
Its four fields are display name, optional source route, local mailbox part of the
email address, and host/domain. Here avery + @ + example.test forms the address;
this use of the word mailbox means the address's local part, not an IMAP folder.
`NIL` means an absent value. Quotes delimit strings, not characters of the address.

`=?UTF-8?Q?Ren=C3=A9?=` is an encoded header word: `UTF-8` names its character encoding,
Q names its encoded-word format, and `=C3=A9` supplies the `UTF-8` bytes for é. It is
not a command argument assigning a capability. Team is an address-group label;
it does not create a mail folder or select a working mailbox.

### Results and implementation notes

Illustrative input and mapping; server text and identifiers can vary.

Input envelope address tuple (name, source route, mailbox, host):
  (`"Avery"` `NIL` `"avery"` `"example.test"`)
Display result: Avery <avery@example.test>
Domain mapping: a single EmailAddressProtocol value in the same list position.

Input encoded name: `=?UTF-8?Q?Ren=C3=A9?=`
Decoded name: René; mailbox/host still supply the actual address.
A group labelled Team with two child addresses becomes one EmailAddress.Group
with two children, not two unrelated top-level entries.

Absent or empty mailbox/host -> empty display string. A failed encoded group-label
decode -> the original label text. These are conversion policies, not SMTP validation.

## References

- [RFC 2047](https://www.rfc-editor.org/rfc/rfc2047.html)
- [RFC 3501, section 7.4.2](https://www.rfc-editor.org/rfc/rfc3501.html#section-7.4.2)
