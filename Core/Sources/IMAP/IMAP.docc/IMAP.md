# ``IMAP``

Access server mailboxes and messages with a SwiftNIO-based client and follow annotated protocol conversations.

## Overview

Start with ``IMAPClient`` to connect, authenticate, select a mailbox, and fetch message data. The walkthrough articles explain concrete command syntax before discussing the results and implementation limits.

Mailbox is the protocol name for the message container an email app usually presents as a folder. The articles distinguish current sequence positions, mailbox-scoped UIDs, flags, capabilities, and unsolicited changes.

Each walkthrough links to the relevant public API. Internal commands and handlers are described as implementation details; they do not need to be public symbols for their articles to be available.

## Topics

### Client API

- ``IMAPClient``
- ``Message``
- ``Envelope``
- ``Server``
- ``Capability``

### Client walkthroughs

- <doc:IMAPClient>

### Commands walkthroughs

- <doc:Commands-AuthenticateCommand>
- <doc:Commands-CapabilityCommand>
- <doc:Commands-CopyCommand>
- <doc:Commands-CreateCommand>
- <doc:Commands-DeleteCommand>
- <doc:Commands-ExamineCommand>
- <doc:Commands-FetchCommand>
- <doc:Commands-IMAPCommand>
- <doc:Commands-ListCommand>
- <doc:Commands-LoginCommand>
- <doc:Commands-MoveCommand>
- <doc:Commands-NamespaceCommand>
- <doc:Commands-NoopCommand>
- <doc:Commands-RenameCommand>
- <doc:Commands-SelectCommand>
- <doc:Commands-StatusCommand>
- <doc:Commands-StoreCommand>
- <doc:Commands-SubscribeCommand>
- <doc:Commands-UIDCopyCommand>
- <doc:Commands-UIDFetchCommand>
- <doc:Commands-UIDMoveCommand>
- <doc:Commands-UIDStoreCommand>
- <doc:Commands-UnsubscribeCommand>
- <doc:Commands-VoidCommand>

### Enums walkthroughs

- <doc:Enums-Authentication>
- <doc:Enums-ConnectionSecurity>
- <doc:Enums-IMAPError>
- <doc:Enums-IdleEvent>

### Extensions walkthroughs

- <doc:Extensions-EmailAddress>
- <doc:Extensions-FetchAttribute>
- <doc:Extensions-Flag>
- <doc:Extensions-GmailLabel>
- <doc:Extensions-Mailbox>
- <doc:Extensions-SequenceNumber>
- <doc:Extensions-UID>

### Handlers walkthroughs

- <doc:Handlers-IdleHandler>
- <doc:Handlers-LoggingHandler>

### Helpers walkthroughs

- <doc:Helpers-ServerMessageDateFormatter>

### Models walkthroughs

- <doc:Models-Capability>
- <doc:Models-Envelope>
- <doc:Models-InternetMessageDate>
- <doc:Models-Message>
- <doc:Models-Namespace>
- <doc:Models-Server>
