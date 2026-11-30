# Internal Implementation

Commands, handlers, and helpers used inside the module. They are not public API.

## Topics

### Categories

- <doc:InternalImplementationCommands>
- <doc:InternalImplementationExtensions>
- <doc:InternalImplementationHandlers>
- <doc:InternalImplementationHelpers>

## Access inventory

Generated from SwiftSyntax declarations by `python3 docs/generate_imap_companion.py`. Compiler symbol graphs remain authoritative; implicit synthesized members and dependency APIs are outside this source inventory. Extensions are containers; their individual members are classified separately.

### Commands/AuthenticateCommand.swift

| Declaration | Access |
| --- | --- |
| ``AuthenticateCommand`` | `internal` |
| ``AuthenticateCommand/authentication`` | `internal` |
| ``AuthenticateCommand/init(_:)`` | `internal` |
| ``AuthenticateCommand/Result`` | `internal` |
| ``AuthenticateCommand/Handler`` | `internal` |
| ``AuthenticateCommand/name`` | `internal` |
| ``AuthenticateCommand/tagged(_:)`` | `internal` |
| ``AuthenticateCommand/handler(tag:promise:)`` | `internal` |
| ``AuthenticateHandler`` | `internal` |
| ``AuthenticateHandler/capabilities`` | `internal; private(set)` |
| ``AuthenticateHandler/failure`` | `internal; private(set)` |
| ``AuthenticateHandler/init(tag:promise:challengeResponse:)`` | `internal` |
| ``AuthenticateHandler/InboundIn`` | `internal` |
| ``AuthenticateHandler/InboundOut`` | `internal` |
| ``AuthenticateHandler/Result`` | `internal` |
| ``AuthenticateHandler/clientBug`` | `internal` |
| ``AuthenticateHandler/promise`` | `internal` |
| ``AuthenticateHandler/tag`` | `internal` |
| ``AuthenticateHandler/init(tag:promise:)`` | `internal` |
| ``AuthenticateHandler/channelRead(context:data:)`` | `internal` |

### Commands/CapabilityCommand.swift

| Declaration | Access |
| --- | --- |
| ``CapabilityCommand`` | `internal` |
| ``CapabilityCommand/Result`` | `internal` |
| ``CapabilityCommand/Handler`` | `internal` |
| ``CapabilityCommand/name`` | `internal` |
| ``CapabilityCommand/tagged(_:)`` | `internal` |
| ``CapabilityHandler`` | `internal` |
| ``CapabilityHandler/InboundIn`` | `internal` |
| ``CapabilityHandler/InboundOut`` | `internal` |
| ``CapabilityHandler/Result`` | `internal` |
| ``CapabilityHandler/capabilities`` | `internal` |
| ``CapabilityHandler/clientBug`` | `internal` |
| ``CapabilityHandler/promise`` | `internal` |
| ``CapabilityHandler/tag`` | `internal` |
| ``CapabilityHandler/init(tag:promise:)`` | `internal` |
| ``CapabilityHandler/channelRead(context:data:)`` | `internal` |

### Commands/CopyCommand.swift

| Declaration | Access |
| --- | --- |
| ``CopyCommand`` | `internal` |
| ``CopyCommand/identifiers`` | `internal` |
| ``CopyCommand/mailboxName`` | `internal` |
| ``CopyCommand/init(_:to:)`` | `internal` |
| ``CopyCommand/Result`` | `internal` |
| ``CopyCommand/Handler`` | `internal` |
| ``CopyCommand/name`` | `internal` |
| ``CopyCommand/tagged(_:)`` | `internal` |

### Commands/CreateCommand.swift

| Declaration | Access |
| --- | --- |
| ``CreateCommand`` | `internal` |
| ``CreateCommand/mailboxName`` | `internal` |
| ``CreateCommand/parameters`` | `internal` |
| ``CreateCommand/init(_:parameters:)`` | `internal` |
| ``CreateCommand/Result`` | `internal` |
| ``CreateCommand/Handler`` | `internal` |
| ``CreateCommand/name`` | `internal` |
| ``CreateCommand/tagged(_:)`` | `internal` |

### Commands/DeleteCommand.swift

| Declaration | Access |
| --- | --- |
| ``DeleteCommand`` | `internal` |
| ``DeleteCommand/mailboxName`` | `internal` |
| ``DeleteCommand/init(_:)`` | `internal` |
| ``DeleteCommand/Result`` | `internal` |
| ``DeleteCommand/Handler`` | `internal` |
| ``DeleteCommand/name`` | `internal` |
| ``DeleteCommand/tagged(_:)`` | `internal` |

### Commands/ExamineCommand.swift

| Declaration | Access |
| --- | --- |
| ``ExamineCommand`` | `internal` |
| ``ExamineCommand/mailboxName`` | `internal` |
| ``ExamineCommand/init(_:)`` | `internal` |
| ``ExamineCommand/Result`` | `internal` |
| ``ExamineCommand/Handler`` | `internal` |
| ``ExamineCommand/name`` | `internal` |
| ``ExamineCommand/tagged(_:)`` | `internal` |
| ``ExamineHandler`` | `internal` |

### Commands/FetchCommand.swift

| Declaration | Access |
| --- | --- |
| ``FetchCommand`` | `internal` |
| ``FetchCommand/identifiers`` | `internal` |
| ``FetchCommand/attributes`` | `internal` |
| ``FetchCommand/init(_:attributes:)`` | `internal` |
| ``FetchCommand/Result`` | `internal` |
| ``FetchCommand/Handler`` | `internal` |
| ``FetchCommand/name`` | `internal` |
| ``FetchCommand/tagged(_:)`` | `internal` |
| ``FetchHandler`` | `internal` |
| ``FetchHandler/messages`` | `internal` |
| ``FetchHandler/isStreaming`` | `internal` |
| ``FetchHandler/InboundIn`` | `internal` |
| ``FetchHandler/InboundOut`` | `internal` |
| ``FetchHandler/Result`` | `internal` |
| ``FetchHandler/clientBug`` | `internal` |
| ``FetchHandler/promise`` | `internal` |
| ``FetchHandler/tag`` | `internal` |
| ``FetchHandler/init(tag:promise:)`` | `internal` |
| ``FetchHandler/channelRead(context:data:)`` | `internal` |

### Commands/IMAPCommand.swift

| Declaration | Access |
| --- | --- |
| ``IMAPCommand`` | `internal` |
| ``IMAPCommand/Result`` | `internal` |
| ``IMAPCommand/Handler`` | `internal` |
| ``IMAPCommand/name`` | `internal` |
| `IMAPCommand/timeout` | `internal` |
| ``IMAPCommand/tagged(_:)`` | `internal` |
| `IMAPCommand/handler(tag:promise:)` | `internal` |
| `IMAPCommand` | `internal` |
| `IMAPCommand/timeout` | `internal` |
| ``IMAPCommand/description`` | `internal` |
| `IMAPCommand/handler(tag:promise:)` | `internal` |
| ``IMAPCommandHandler`` | `internal` |
| ``IMAPCommandHandler/Result`` | `internal` |
| ``IMAPCommandHandler/init(tag:promise:)`` | `internal` |
| ``IMAPCommandHandler/promise`` | `internal` |
| ``IMAPCommandHandler/tag`` | `internal` |
| ``IMAPCommandHandler/clientBug`` | `internal` |
| `IMAPCommandHandler` | `internal` |
| ``IMAPCommandHandler/errorCaught(context:error:)`` | `internal` |
| `IMAPCommandHandler` | `internal` |
| ``IMAPCommandHandler/channelRead(context:data:)`` | `internal` |
| `Int64` | `internal` |
| `Int64/timeout` | `internal` |
| `Response` | `internal` |
| `Response/clientBug` | `internal` |
| `TaggedResponse.State` | `internal` |
| `TaggedResponse.State/responseText` | `internal` |

### Commands/ListCommand.swift

| Declaration | Access |
| --- | --- |
| ``ListCommand`` | `internal` |
| ``ListCommand/options`` | `internal` |
| ``ListCommand/wildcard`` | `internal` |
| ``ListCommand/init(options:wildcard:)`` | `internal` |
| ``ListCommand/Result`` | `internal` |
| ``ListCommand/Handler`` | `internal` |
| ``ListCommand/name`` | `internal` |
| ``ListCommand/tagged(_:)`` | `internal` |
| ``ListHandler`` | `internal` |
| ``ListHandler/InboundIn`` | `internal` |
| ``ListHandler/InboundOut`` | `internal` |
| ``ListHandler/Result`` | `internal` |
| ``ListHandler/mailboxes`` | `internal` |
| ``ListHandler/status`` | `internal` |
| ``ListHandler/clientBug`` | `internal` |
| ``ListHandler/promise`` | `internal` |
| ``ListHandler/tag`` | `internal` |
| ``ListHandler/init(tag:promise:)`` | `internal` |
| ``ListHandler/channelRead(context:data:)`` | `internal` |
| `[ReturnOption]` | `internal` |
| `[ReturnOption]/standard` | `internal` |
| `[ReturnOption]/filtered(_:)` | `internal` |
| `MailboxName` | `internal` |
| `MailboxName/reference` | `internal` |
| `MailboxPatterns` | `internal` |
| `MailboxPatterns/mailbox(_:)` | `internal` |

### Commands/LoginCommand.swift

| Declaration | Access |
| --- | --- |
| ``LoginCommand`` | `internal` |
| ``LoginCommand/username`` | `internal` |
| ``LoginCommand/password`` | `internal` |
| ``LoginCommand/Result`` | `internal` |
| ``LoginCommand/Handler`` | `internal` |
| ``LoginCommand/name`` | `internal` |
| ``LoginCommand/tagged(_:)`` | `internal` |

### Commands/MoveCommand.swift

| Declaration | Access |
| --- | --- |
| ``MoveCommand`` | `internal` |
| ``MoveCommand/identifiers`` | `internal` |
| ``MoveCommand/mailboxName`` | `internal` |
| ``MoveCommand/init(_:to:)`` | `internal` |
| ``MoveCommand/Result`` | `internal` |
| ``MoveCommand/Handler`` | `internal` |
| ``MoveCommand/name`` | `internal` |
| ``MoveCommand/tagged(_:)`` | `internal` |

### Commands/NamespaceCommand.swift

| Declaration | Access |
| --- | --- |
| ``NamespaceCommand`` | `internal` |
| ``NamespaceCommand/Result`` | `internal` |
| ``NamespaceCommand/Handler`` | `internal` |
| ``NamespaceCommand/name`` | `internal` |
| ``NamespaceCommand/tagged(_:)`` | `internal` |
| ``NamespaceHandler`` | `internal` |
| ``NamespaceHandler/InboundIn`` | `internal` |
| ``NamespaceHandler/InboundOut`` | `internal` |
| ``NamespaceHandler/Result`` | `internal` |
| ``NamespaceHandler/namespaces`` | `internal` |
| ``NamespaceHandler/clientBug`` | `internal` |
| ``NamespaceHandler/promise`` | `internal` |
| ``NamespaceHandler/tag`` | `internal` |
| ``NamespaceHandler/init(tag:promise:)`` | `internal` |
| ``NamespaceHandler/channelRead(context:data:)`` | `internal` |

### Commands/NoopCommand.swift

| Declaration | Access |
| --- | --- |
| ``NoopCommand`` | `internal` |
| ``NoopCommand/Result`` | `internal` |
| ``NoopCommand/Handler`` | `internal` |
| ``NoopCommand/name`` | `internal` |
| ``NoopCommand/tagged(_:)`` | `internal` |
| ``NoopHandler`` | `internal` |
| ``NoopHandler/events`` | `internal; private(set)` |
| ``NoopHandler/InboundIn`` | `internal` |
| ``NoopHandler/InboundOut`` | `internal` |
| ``NoopHandler/Result`` | `internal` |
| ``NoopHandler/clientBug`` | `internal` |
| ``NoopHandler/promise`` | `internal` |
| ``NoopHandler/tag`` | `internal` |
| ``NoopHandler/init(tag:promise:)`` | `internal` |
| ``NoopHandler/channelRead(context:data:)`` | `internal` |

### Commands/RenameCommand.swift

| Declaration | Access |
| --- | --- |
| ``RenameCommand`` | `internal` |
| ``RenameCommand/mailboxName`` | `internal` |
| ``RenameCommand/targetName`` | `internal` |
| ``RenameCommand/init(_:to:)`` | `internal` |
| ``RenameCommand/Result`` | `internal` |
| ``RenameCommand/Handler`` | `internal` |
| ``RenameCommand/name`` | `internal` |
| ``RenameCommand/tagged(_:)`` | `internal` |

### Commands/SelectCommand.swift

| Declaration | Access |
| --- | --- |
| ``SelectCommand`` | `internal` |
| ``SelectCommand/mailboxName`` | `internal` |
| ``SelectCommand/init(_:)`` | `internal` |
| ``SelectCommand/Result`` | `internal` |
| ``SelectCommand/Handler`` | `internal` |
| ``SelectCommand/name`` | `internal` |
| ``SelectCommand/tagged(_:)`` | `internal` |
| ``SelectHandler`` | `internal` |
| ``SelectHandler/InboundIn`` | `internal` |
| ``SelectHandler/InboundOut`` | `internal` |
| ``SelectHandler/Result`` | `internal` |
| ``SelectHandler/status`` | `internal` |
| ``SelectHandler/clientBug`` | `internal` |
| ``SelectHandler/promise`` | `internal` |
| ``SelectHandler/tag`` | `internal` |
| ``SelectHandler/init(tag:promise:)`` | `internal` |
| ``SelectHandler/channelRead(context:data:)`` | `internal` |

### Commands/StatusCommand.swift

| Declaration | Access |
| --- | --- |
| ``StatusCommand`` | `internal` |
| ``StatusCommand/mailboxName`` | `internal` |
| ``StatusCommand/attributes`` | `internal` |
| ``StatusCommand/init(_:attributes:)`` | `internal` |
| ``StatusCommand/Result`` | `internal` |
| ``StatusCommand/Handler`` | `internal` |
| ``StatusCommand/name`` | `internal` |
| ``StatusCommand/tagged(_:)`` | `internal` |
| ``StatusHandler`` | `internal` |
| ``StatusHandler/status`` | `internal; private(set)` |
| ``StatusHandler/InboundIn`` | `internal` |
| ``StatusHandler/InboundOut`` | `internal` |
| ``StatusHandler/Result`` | `internal` |
| ``StatusHandler/clientBug`` | `internal` |
| ``StatusHandler/promise`` | `internal` |
| ``StatusHandler/tag`` | `internal` |
| ``StatusHandler/init(tag:promise:)`` | `internal` |
| ``StatusHandler/channelRead(context:data:)`` | `internal` |
| `[MailboxAttribute]` | `internal` |
| `[MailboxAttribute]/extended(_:)` | `internal` |
| `[MailboxAttribute]/extended(_:)` | `internal` |
| `[MailboxAttribute]/standard` | `internal` |

### Commands/StoreCommand.swift

| Declaration | Access |
| --- | --- |
| ``StoreCommand`` | `internal` |
| ``StoreCommand/identifiers`` | `internal` |
| ``StoreCommand/data`` | `internal` |
| ``StoreCommand/init(_:data:)`` | `internal` |
| ``StoreCommand/Result`` | `internal` |
| ``StoreCommand/Handler`` | `internal` |
| ``StoreCommand/name`` | `internal` |
| ``StoreCommand/tagged(_:)`` | `internal` |

### Commands/SubscribeCommand.swift

| Declaration | Access |
| --- | --- |
| ``SubscribeCommand`` | `internal` |
| ``SubscribeCommand/mailboxName`` | `internal` |
| ``SubscribeCommand/init(_:)`` | `internal` |
| ``SubscribeCommand/Result`` | `internal` |
| ``SubscribeCommand/Handler`` | `internal` |
| ``SubscribeCommand/name`` | `internal` |
| ``SubscribeCommand/tagged(_:)`` | `internal` |

### Commands/UIDCopyCommand.swift

| Declaration | Access |
| --- | --- |
| ``UIDCopyCommand`` | `internal` |
| ``UIDCopyCommand/identifiers`` | `internal` |
| ``UIDCopyCommand/mailboxName`` | `internal` |
| ``UIDCopyCommand/init(_:to:)`` | `internal` |
| ``UIDCopyCommand/Result`` | `internal` |
| ``UIDCopyCommand/Handler`` | `internal` |
| ``UIDCopyCommand/name`` | `internal` |
| ``UIDCopyCommand/tagged(_:)`` | `internal` |

### Commands/UIDFetchCommand.swift

| Declaration | Access |
| --- | --- |
| ``UIDFetchCommand`` | `internal` |
| ``UIDFetchCommand/identifiers`` | `internal` |
| ``UIDFetchCommand/attributes`` | `internal` |
| ``UIDFetchCommand/init(_:attributes:)`` | `internal` |
| ``UIDFetchCommand/Result`` | `internal` |
| ``UIDFetchCommand/Handler`` | `internal` |
| ``UIDFetchCommand/name`` | `internal` |
| ``UIDFetchCommand/tagged(_:)`` | `internal` |

### Commands/UIDMoveCommand.swift

| Declaration | Access |
| --- | --- |
| ``UIDMoveCommand`` | `internal` |
| ``UIDMoveCommand/identifiers`` | `internal` |
| ``UIDMoveCommand/mailboxName`` | `internal` |
| ``UIDMoveCommand/init(_:to:)`` | `internal` |
| ``UIDMoveCommand/Result`` | `internal` |
| ``UIDMoveCommand/Handler`` | `internal` |
| ``UIDMoveCommand/name`` | `internal` |
| ``UIDMoveCommand/tagged(_:)`` | `internal` |

### Commands/UIDStoreCommand.swift

| Declaration | Access |
| --- | --- |
| ``UIDStoreCommand`` | `internal` |
| ``UIDStoreCommand/identifiers`` | `internal` |
| ``UIDStoreCommand/data`` | `internal` |
| ``UIDStoreCommand/init(_:data:)`` | `internal` |
| ``UIDStoreCommand/Result`` | `internal` |
| ``UIDStoreCommand/Handler`` | `internal` |
| ``UIDStoreCommand/name`` | `internal` |
| ``UIDStoreCommand/tagged(_:)`` | `internal` |

### Commands/UnsubscribeCommand.swift

| Declaration | Access |
| --- | --- |
| ``UnsubscribeCommand`` | `internal` |
| ``UnsubscribeCommand/mailboxName`` | `internal` |
| ``UnsubscribeCommand/init(_:)`` | `internal` |
| ``UnsubscribeCommand/Result`` | `internal` |
| ``UnsubscribeCommand/Handler`` | `internal` |
| ``UnsubscribeCommand/name`` | `internal` |
| ``UnsubscribeCommand/tagged(_:)`` | `internal` |

### Commands/VoidCommand.swift

| Declaration | Access |
| --- | --- |
| ``VoidCommand`` | `internal` |
| ``VoidCommand/command`` | `internal` |
| ``VoidCommand/init(_:)`` | `internal` |
| ``VoidCommand/Result`` | `internal` |
| ``VoidCommand/Handler`` | `internal` |
| ``VoidCommand/name`` | `internal` |
| ``VoidCommand/tagged(_:)`` | `internal` |
| ``VoidResultHandler`` | `internal` |
| ``VoidResultHandler/InboundIn`` | `internal` |
| ``VoidResultHandler/InboundOut`` | `internal` |
| ``VoidResultHandler/Result`` | `internal` |
| ``VoidResultHandler/clientBug`` | `internal` |
| ``VoidResultHandler/promise`` | `internal` |
| ``VoidResultHandler/tag`` | `internal` |
| ``VoidResultHandler/init(tag:promise:)`` | `internal` |

### Enums/Authentication.swift

| Declaration | Access |
| --- | --- |
| ``Authentication/initialResponse`` | `internal` |
| ``Authentication/challengeResponse`` | `internal` |

### Enums/IMAPError.swift

| Declaration | Access |
| --- | --- |
| ``IMAPError/init(_:)`` | `internal` |
| ``IMAPError/init(_:executing:)`` | `internal` |
| ``IMAPError/capabilityNotSupported(_:)-type.method`` | `internal` |
| ``IMAPError/commandFailed(_:)-type.method`` | `internal` |
| ``IMAPError/commandNotSupported(_:)-type.method`` | `internal` |
| ``IMAPError/unexpectedResponse(_:)-type.method`` | `internal` |

### Extensions/EmailAddress.swift

| Declaration | Access |
| --- | --- |
| `[EmailAddressListElement]` | `internal` |
| `[EmailAddressListElement]/addresses` | `internal` |
| `EmailAddressListElement` | `internal` |
| `EmailAddressListElement/address` | `internal` |

### Extensions/FetchAttribute.swift

| Declaration | Access |
| --- | --- |
| `[FetchAttribute]/filtered(_:)` | `internal` |

### Extensions/SequenceNumber.swift

| Declaration | Access |
| --- | --- |
| `SequenceSet` | `internal` |
| `SequenceSet/init(_:)` | `internal` |

### Extensions/UID.swift

| Declaration | Access |
| --- | --- |
| `UIDSet` | `internal` |
| `UIDSet/init(_:)` | `internal` |

### Handlers/IdleHandler.swift

| Declaration | Access |
| --- | --- |
| ``IdleHandler`` | `internal` |
| ``IdleHandler/Continuation`` | `internal` |
| ``IdleHandler/continuation`` | `internal; private(set)` |
| ``IdleHandler/init(tag:promise:continuation:)`` | `internal` |
| ``IdleHandler/InboundIn`` | `internal` |
| ``IdleHandler/InboundOut`` | `internal` |
| ``IdleHandler/Result`` | `internal` |
| ``IdleHandler/clientBug`` | `internal` |
| ``IdleHandler/promise`` | `internal` |
| ``IdleHandler/tag`` | `internal` |
| ``IdleHandler/init(tag:promise:)`` | `internal` |
| ``IdleHandler/channelRead(context:data:)`` | `internal` |

### Handlers/LoggingHandler.swift

| Declaration | Access |
| --- | --- |
| ``LoggingHandler`` | `internal` |
| ``LoggingHandler/logger`` | `internal` |
| ``LoggingHandler/init(_:)`` | `internal` |
| ``LoggingHandler/InboundIn`` | `internal` |
| ``LoggingHandler/OutboundIn`` | `internal` |
| ``LoggingHandler/write(context:data:promise:)`` | `internal` |
| ``LoggingHandler/channelRead(context:data:)`` | `internal` |

### Helpers/ServerMessageDateFormatter.swift

| Declaration | Access |
| --- | --- |
| ``ServerMessageDateFormatter`` | `internal` |
| ``ServerMessageDateFormatter/dateFormat`` | `internal` |
| ``ServerMessageDateFormatter/string(from:)`` | `internal` |
| ``ServerMessageDateFormatter/date(from:)`` | `internal` |
| ``ServerMessageDateFormatter/init()`` | `internal` |
| `Date` | `internal` |
| `Date/serverMessageDateFormat()` | `internal` |
| `Date/init(serverMessageDate:)` | `internal` |
| `Date/init(serverMessageDate:)` | `internal` |
| `String` | `internal` |
| `String/serverMessageDate` | `internal` |

### IMAPClient.swift

| Declaration | Access |
| --- | --- |
| `Character/prefix` | `internal` |

### Models/AuthenticationFailure.swift

| Declaration | Access |
| --- | --- |
| ``AuthenticationFailure/init(_:)`` | `internal` |

### Models/Capability.swift

| Declaration | Access |
| --- | --- |
| ``Capability/init(_:)`` | `internal` |

### Models/Envelope.swift

| Declaration | Access |
| --- | --- |
| ``Envelope/init(_:)`` | `internal` |
| `String` | `internal` |
| `String/init(_:)` | `internal` |

### Models/InternetMessageDate.swift

| Declaration | Access |
| --- | --- |
| ``InternetMessageDate/init(internetMessageDate:)`` | `internal` |
| `TimeZone` | `internal` |
| `TimeZone/init(internetMessageDate:)` | `internal` |

### Models/Message.swift

| Declaration | Access |
| --- | --- |
| ``Message/Component/init(_:)`` | `internal` |
| ``Message/merging(_:)`` | `internal` |
| ``Message/init(_:)`` | `internal` |
