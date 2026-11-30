# Commands

Internal Implementation symbols in the Commands category.

## Topics

### Types

- ``AuthenticateCommand``
- ``CapabilityCommand``
- ``CopyCommand``
- ``CreateCommand``
- ``DeleteCommand``
- ``ExamineCommand``
- ``FetchCommand``
- ``IMAPCommand``
- ``ListCommand``
- ``LoginCommand``
- ``MoveCommand``
- ``NamespaceCommand``
- ``NoopCommand``
- ``RenameCommand``
- ``SelectCommand``
- ``StatusCommand``
- ``StoreCommand``
- ``SubscribeCommand``
- ``UIDCopyCommand``
- ``UIDFetchCommand``
- ``UIDMoveCommand``
- ``UIDStoreCommand``
- ``UnsubscribeCommand``
- ``VoidCommand``

## Access inventory

| Declaration | Access | Source |
| --- | --- | --- |
| `AuthenticateCommand` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateCommand/authentication` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateCommand/init(_:)` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateCommand/Result` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateCommand/Handler` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateCommand/name` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateCommand/tagged(_:)` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateCommand/handler(tag:promise:)` | `internal` | `Commands/AuthenticateCommand.swift` |
| `CapabilityCommand` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityCommand/Result` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityCommand/Handler` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityCommand/name` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityCommand/tagged(_:)` | `internal` | `Commands/CapabilityCommand.swift` |
| `CopyCommand` | `internal` | `Commands/CopyCommand.swift` |
| `CopyCommand/identifiers` | `internal` | `Commands/CopyCommand.swift` |
| `CopyCommand/mailboxName` | `internal` | `Commands/CopyCommand.swift` |
| `CopyCommand/init(_:to:)` | `internal` | `Commands/CopyCommand.swift` |
| `CopyCommand/Result` | `internal` | `Commands/CopyCommand.swift` |
| `CopyCommand/Handler` | `internal` | `Commands/CopyCommand.swift` |
| `CopyCommand/name` | `internal` | `Commands/CopyCommand.swift` |
| `CopyCommand/tagged(_:)` | `internal` | `Commands/CopyCommand.swift` |
| `CreateCommand` | `internal` | `Commands/CreateCommand.swift` |
| `CreateCommand/mailboxName` | `internal` | `Commands/CreateCommand.swift` |
| `CreateCommand/parameters` | `internal` | `Commands/CreateCommand.swift` |
| `CreateCommand/init(_:parameters:)` | `internal` | `Commands/CreateCommand.swift` |
| `CreateCommand/Result` | `internal` | `Commands/CreateCommand.swift` |
| `CreateCommand/Handler` | `internal` | `Commands/CreateCommand.swift` |
| `CreateCommand/name` | `internal` | `Commands/CreateCommand.swift` |
| `CreateCommand/tagged(_:)` | `internal` | `Commands/CreateCommand.swift` |
| `DeleteCommand` | `internal` | `Commands/DeleteCommand.swift` |
| `DeleteCommand/mailboxName` | `internal` | `Commands/DeleteCommand.swift` |
| `DeleteCommand/init(_:)` | `internal` | `Commands/DeleteCommand.swift` |
| `DeleteCommand/Result` | `internal` | `Commands/DeleteCommand.swift` |
| `DeleteCommand/Handler` | `internal` | `Commands/DeleteCommand.swift` |
| `DeleteCommand/name` | `internal` | `Commands/DeleteCommand.swift` |
| `DeleteCommand/tagged(_:)` | `internal` | `Commands/DeleteCommand.swift` |
| `ExamineCommand` | `internal` | `Commands/ExamineCommand.swift` |
| `ExamineCommand/mailboxName` | `internal` | `Commands/ExamineCommand.swift` |
| `ExamineCommand/init(_:)` | `internal` | `Commands/ExamineCommand.swift` |
| `ExamineCommand/Result` | `internal` | `Commands/ExamineCommand.swift` |
| `ExamineCommand/Handler` | `internal` | `Commands/ExamineCommand.swift` |
| `ExamineCommand/name` | `internal` | `Commands/ExamineCommand.swift` |
| `ExamineCommand/tagged(_:)` | `internal` | `Commands/ExamineCommand.swift` |
| `FetchCommand` | `internal` | `Commands/FetchCommand.swift` |
| `FetchCommand/identifiers` | `internal` | `Commands/FetchCommand.swift` |
| `FetchCommand/attributes` | `internal` | `Commands/FetchCommand.swift` |
| `FetchCommand/init(_:attributes:)` | `internal` | `Commands/FetchCommand.swift` |
| `FetchCommand/Result` | `internal` | `Commands/FetchCommand.swift` |
| `FetchCommand/Handler` | `internal` | `Commands/FetchCommand.swift` |
| `FetchCommand/name` | `internal` | `Commands/FetchCommand.swift` |
| `FetchCommand/tagged(_:)` | `internal` | `Commands/FetchCommand.swift` |
| `IMAPCommand` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommand/Result` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommand/Handler` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommand/name` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommand/timeout` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommand/tagged(_:)` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommand/handler(tag:promise:)` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommand` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommand/timeout` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommand/description` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommand/handler(tag:promise:)` | `internal` | `Commands/IMAPCommand.swift` |
| `Int64` | `internal` | `Commands/IMAPCommand.swift` |
| `Int64/timeout` | `internal` | `Commands/IMAPCommand.swift` |
| `Response` | `internal` | `Commands/IMAPCommand.swift` |
| `Response/clientBug` | `internal` | `Commands/IMAPCommand.swift` |
| `TaggedResponse.State` | `internal` | `Commands/IMAPCommand.swift` |
| `TaggedResponse.State/responseText` | `internal` | `Commands/IMAPCommand.swift` |
| `ListCommand` | `internal` | `Commands/ListCommand.swift` |
| `ListCommand/options` | `internal` | `Commands/ListCommand.swift` |
| `ListCommand/wildcard` | `internal` | `Commands/ListCommand.swift` |
| `ListCommand/init(options:wildcard:)` | `internal` | `Commands/ListCommand.swift` |
| `ListCommand/Result` | `internal` | `Commands/ListCommand.swift` |
| `ListCommand/Handler` | `internal` | `Commands/ListCommand.swift` |
| `ListCommand/name` | `internal` | `Commands/ListCommand.swift` |
| `ListCommand/tagged(_:)` | `internal` | `Commands/ListCommand.swift` |
| `[ReturnOption]` | `internal` | `Commands/ListCommand.swift` |
| `[ReturnOption]/standard` | `internal` | `Commands/ListCommand.swift` |
| `[ReturnOption]/filtered(_:)` | `internal` | `Commands/ListCommand.swift` |
| `MailboxName` | `internal` | `Commands/ListCommand.swift` |
| `MailboxName/reference` | `internal` | `Commands/ListCommand.swift` |
| `MailboxPatterns` | `internal` | `Commands/ListCommand.swift` |
| `MailboxPatterns/mailbox(_:)` | `internal` | `Commands/ListCommand.swift` |
| `LoginCommand` | `internal` | `Commands/LoginCommand.swift` |
| `LoginCommand/username` | `internal` | `Commands/LoginCommand.swift` |
| `LoginCommand/password` | `internal` | `Commands/LoginCommand.swift` |
| `LoginCommand/Result` | `internal` | `Commands/LoginCommand.swift` |
| `LoginCommand/Handler` | `internal` | `Commands/LoginCommand.swift` |
| `LoginCommand/name` | `internal` | `Commands/LoginCommand.swift` |
| `LoginCommand/tagged(_:)` | `internal` | `Commands/LoginCommand.swift` |
| `MoveCommand` | `internal` | `Commands/MoveCommand.swift` |
| `MoveCommand/identifiers` | `internal` | `Commands/MoveCommand.swift` |
| `MoveCommand/mailboxName` | `internal` | `Commands/MoveCommand.swift` |
| `MoveCommand/init(_:to:)` | `internal` | `Commands/MoveCommand.swift` |
| `MoveCommand/Result` | `internal` | `Commands/MoveCommand.swift` |
| `MoveCommand/Handler` | `internal` | `Commands/MoveCommand.swift` |
| `MoveCommand/name` | `internal` | `Commands/MoveCommand.swift` |
| `MoveCommand/tagged(_:)` | `internal` | `Commands/MoveCommand.swift` |
| `NamespaceCommand` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceCommand/Result` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceCommand/Handler` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceCommand/name` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceCommand/tagged(_:)` | `internal` | `Commands/NamespaceCommand.swift` |
| `NoopCommand` | `internal` | `Commands/NoopCommand.swift` |
| `NoopCommand/Result` | `internal` | `Commands/NoopCommand.swift` |
| `NoopCommand/Handler` | `internal` | `Commands/NoopCommand.swift` |
| `NoopCommand/name` | `internal` | `Commands/NoopCommand.swift` |
| `NoopCommand/tagged(_:)` | `internal` | `Commands/NoopCommand.swift` |
| `RenameCommand` | `internal` | `Commands/RenameCommand.swift` |
| `RenameCommand/mailboxName` | `internal` | `Commands/RenameCommand.swift` |
| `RenameCommand/targetName` | `internal` | `Commands/RenameCommand.swift` |
| `RenameCommand/init(_:to:)` | `internal` | `Commands/RenameCommand.swift` |
| `RenameCommand/Result` | `internal` | `Commands/RenameCommand.swift` |
| `RenameCommand/Handler` | `internal` | `Commands/RenameCommand.swift` |
| `RenameCommand/name` | `internal` | `Commands/RenameCommand.swift` |
| `RenameCommand/tagged(_:)` | `internal` | `Commands/RenameCommand.swift` |
| `SelectCommand` | `internal` | `Commands/SelectCommand.swift` |
| `SelectCommand/mailboxName` | `internal` | `Commands/SelectCommand.swift` |
| `SelectCommand/init(_:)` | `internal` | `Commands/SelectCommand.swift` |
| `SelectCommand/Result` | `internal` | `Commands/SelectCommand.swift` |
| `SelectCommand/Handler` | `internal` | `Commands/SelectCommand.swift` |
| `SelectCommand/name` | `internal` | `Commands/SelectCommand.swift` |
| `SelectCommand/tagged(_:)` | `internal` | `Commands/SelectCommand.swift` |
| `StatusCommand` | `internal` | `Commands/StatusCommand.swift` |
| `StatusCommand/mailboxName` | `internal` | `Commands/StatusCommand.swift` |
| `StatusCommand/attributes` | `internal` | `Commands/StatusCommand.swift` |
| `StatusCommand/init(_:attributes:)` | `internal` | `Commands/StatusCommand.swift` |
| `StatusCommand/Result` | `internal` | `Commands/StatusCommand.swift` |
| `StatusCommand/Handler` | `internal` | `Commands/StatusCommand.swift` |
| `StatusCommand/name` | `internal` | `Commands/StatusCommand.swift` |
| `StatusCommand/tagged(_:)` | `internal` | `Commands/StatusCommand.swift` |
| `[MailboxAttribute]` | `internal` | `Commands/StatusCommand.swift` |
| `[MailboxAttribute]/extended(_:)` | `internal` | `Commands/StatusCommand.swift` |
| `[MailboxAttribute]/extended(_:)` | `internal` | `Commands/StatusCommand.swift` |
| `[MailboxAttribute]/standard` | `internal` | `Commands/StatusCommand.swift` |
| `StoreCommand` | `internal` | `Commands/StoreCommand.swift` |
| `StoreCommand/identifiers` | `internal` | `Commands/StoreCommand.swift` |
| `StoreCommand/data` | `internal` | `Commands/StoreCommand.swift` |
| `StoreCommand/init(_:data:)` | `internal` | `Commands/StoreCommand.swift` |
| `StoreCommand/Result` | `internal` | `Commands/StoreCommand.swift` |
| `StoreCommand/Handler` | `internal` | `Commands/StoreCommand.swift` |
| `StoreCommand/name` | `internal` | `Commands/StoreCommand.swift` |
| `StoreCommand/tagged(_:)` | `internal` | `Commands/StoreCommand.swift` |
| `SubscribeCommand` | `internal` | `Commands/SubscribeCommand.swift` |
| `SubscribeCommand/mailboxName` | `internal` | `Commands/SubscribeCommand.swift` |
| `SubscribeCommand/init(_:)` | `internal` | `Commands/SubscribeCommand.swift` |
| `SubscribeCommand/Result` | `internal` | `Commands/SubscribeCommand.swift` |
| `SubscribeCommand/Handler` | `internal` | `Commands/SubscribeCommand.swift` |
| `SubscribeCommand/name` | `internal` | `Commands/SubscribeCommand.swift` |
| `SubscribeCommand/tagged(_:)` | `internal` | `Commands/SubscribeCommand.swift` |
| `UIDCopyCommand` | `internal` | `Commands/UIDCopyCommand.swift` |
| `UIDCopyCommand/identifiers` | `internal` | `Commands/UIDCopyCommand.swift` |
| `UIDCopyCommand/mailboxName` | `internal` | `Commands/UIDCopyCommand.swift` |
| `UIDCopyCommand/init(_:to:)` | `internal` | `Commands/UIDCopyCommand.swift` |
| `UIDCopyCommand/Result` | `internal` | `Commands/UIDCopyCommand.swift` |
| `UIDCopyCommand/Handler` | `internal` | `Commands/UIDCopyCommand.swift` |
| `UIDCopyCommand/name` | `internal` | `Commands/UIDCopyCommand.swift` |
| `UIDCopyCommand/tagged(_:)` | `internal` | `Commands/UIDCopyCommand.swift` |
| `UIDFetchCommand` | `internal` | `Commands/UIDFetchCommand.swift` |
| `UIDFetchCommand/identifiers` | `internal` | `Commands/UIDFetchCommand.swift` |
| `UIDFetchCommand/attributes` | `internal` | `Commands/UIDFetchCommand.swift` |
| `UIDFetchCommand/init(_:attributes:)` | `internal` | `Commands/UIDFetchCommand.swift` |
| `UIDFetchCommand/Result` | `internal` | `Commands/UIDFetchCommand.swift` |
| `UIDFetchCommand/Handler` | `internal` | `Commands/UIDFetchCommand.swift` |
| `UIDFetchCommand/name` | `internal` | `Commands/UIDFetchCommand.swift` |
| `UIDFetchCommand/tagged(_:)` | `internal` | `Commands/UIDFetchCommand.swift` |
| `UIDMoveCommand` | `internal` | `Commands/UIDMoveCommand.swift` |
| `UIDMoveCommand/identifiers` | `internal` | `Commands/UIDMoveCommand.swift` |
| `UIDMoveCommand/mailboxName` | `internal` | `Commands/UIDMoveCommand.swift` |
| `UIDMoveCommand/init(_:to:)` | `internal` | `Commands/UIDMoveCommand.swift` |
| `UIDMoveCommand/Result` | `internal` | `Commands/UIDMoveCommand.swift` |
| `UIDMoveCommand/Handler` | `internal` | `Commands/UIDMoveCommand.swift` |
| `UIDMoveCommand/name` | `internal` | `Commands/UIDMoveCommand.swift` |
| `UIDMoveCommand/tagged(_:)` | `internal` | `Commands/UIDMoveCommand.swift` |
| `UIDStoreCommand` | `internal` | `Commands/UIDStoreCommand.swift` |
| `UIDStoreCommand/identifiers` | `internal` | `Commands/UIDStoreCommand.swift` |
| `UIDStoreCommand/data` | `internal` | `Commands/UIDStoreCommand.swift` |
| `UIDStoreCommand/init(_:data:)` | `internal` | `Commands/UIDStoreCommand.swift` |
| `UIDStoreCommand/Result` | `internal` | `Commands/UIDStoreCommand.swift` |
| `UIDStoreCommand/Handler` | `internal` | `Commands/UIDStoreCommand.swift` |
| `UIDStoreCommand/name` | `internal` | `Commands/UIDStoreCommand.swift` |
| `UIDStoreCommand/tagged(_:)` | `internal` | `Commands/UIDStoreCommand.swift` |
| `UnsubscribeCommand` | `internal` | `Commands/UnsubscribeCommand.swift` |
| `UnsubscribeCommand/mailboxName` | `internal` | `Commands/UnsubscribeCommand.swift` |
| `UnsubscribeCommand/init(_:)` | `internal` | `Commands/UnsubscribeCommand.swift` |
| `UnsubscribeCommand/Result` | `internal` | `Commands/UnsubscribeCommand.swift` |
| `UnsubscribeCommand/Handler` | `internal` | `Commands/UnsubscribeCommand.swift` |
| `UnsubscribeCommand/name` | `internal` | `Commands/UnsubscribeCommand.swift` |
| `UnsubscribeCommand/tagged(_:)` | `internal` | `Commands/UnsubscribeCommand.swift` |
| `VoidCommand` | `internal` | `Commands/VoidCommand.swift` |
| `VoidCommand/command` | `internal` | `Commands/VoidCommand.swift` |
| `VoidCommand/init(_:)` | `internal` | `Commands/VoidCommand.swift` |
| `VoidCommand/Result` | `internal` | `Commands/VoidCommand.swift` |
| `VoidCommand/Handler` | `internal` | `Commands/VoidCommand.swift` |
| `VoidCommand/name` | `internal` | `Commands/VoidCommand.swift` |
| `VoidCommand/tagged(_:)` | `internal` | `Commands/VoidCommand.swift` |
