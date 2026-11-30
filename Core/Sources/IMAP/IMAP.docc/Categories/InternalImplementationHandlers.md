# Handlers

Internal Implementation symbols in the Handlers category.

## Topics

### Types

- ``AuthenticateHandler``
- ``CapabilityHandler``
- ``ExamineHandler``
- ``FetchHandler``
- ``IMAPCommandHandler``
- ``ListHandler``
- ``NamespaceHandler``
- ``NoopHandler``
- ``SelectHandler``
- ``StatusHandler``
- ``VoidResultHandler``
- ``IdleHandler``
- ``LoggingHandler``

## Access inventory

| Declaration | Access | Source |
| --- | --- | --- |
| `AuthenticateHandler` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateHandler/capabilities` | `internal; private(set)` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateHandler/failure` | `internal; private(set)` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateHandler/init(tag:promise:challengeResponse:)` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateHandler/InboundIn` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateHandler/InboundOut` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateHandler/Result` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateHandler/clientBug` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateHandler/promise` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateHandler/tag` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateHandler/init(tag:promise:)` | `internal` | `Commands/AuthenticateCommand.swift` |
| `AuthenticateHandler/channelRead(context:data:)` | `internal` | `Commands/AuthenticateCommand.swift` |
| `CapabilityHandler` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityHandler/InboundIn` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityHandler/InboundOut` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityHandler/Result` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityHandler/capabilities` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityHandler/clientBug` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityHandler/promise` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityHandler/tag` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityHandler/init(tag:promise:)` | `internal` | `Commands/CapabilityCommand.swift` |
| `CapabilityHandler/channelRead(context:data:)` | `internal` | `Commands/CapabilityCommand.swift` |
| `ExamineHandler` | `internal` | `Commands/ExamineCommand.swift` |
| `FetchHandler` | `internal` | `Commands/FetchCommand.swift` |
| `FetchHandler/messages` | `internal` | `Commands/FetchCommand.swift` |
| `FetchHandler/isStreaming` | `internal` | `Commands/FetchCommand.swift` |
| `FetchHandler/InboundIn` | `internal` | `Commands/FetchCommand.swift` |
| `FetchHandler/InboundOut` | `internal` | `Commands/FetchCommand.swift` |
| `FetchHandler/Result` | `internal` | `Commands/FetchCommand.swift` |
| `FetchHandler/clientBug` | `internal` | `Commands/FetchCommand.swift` |
| `FetchHandler/promise` | `internal` | `Commands/FetchCommand.swift` |
| `FetchHandler/tag` | `internal` | `Commands/FetchCommand.swift` |
| `FetchHandler/init(tag:promise:)` | `internal` | `Commands/FetchCommand.swift` |
| `FetchHandler/channelRead(context:data:)` | `internal` | `Commands/FetchCommand.swift` |
| `IMAPCommandHandler` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommandHandler/Result` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommandHandler/init(tag:promise:)` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommandHandler/promise` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommandHandler/tag` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommandHandler/clientBug` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommandHandler` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommandHandler/errorCaught(context:error:)` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommandHandler` | `internal` | `Commands/IMAPCommand.swift` |
| `IMAPCommandHandler/channelRead(context:data:)` | `internal` | `Commands/IMAPCommand.swift` |
| `ListHandler` | `internal` | `Commands/ListCommand.swift` |
| `ListHandler/InboundIn` | `internal` | `Commands/ListCommand.swift` |
| `ListHandler/InboundOut` | `internal` | `Commands/ListCommand.swift` |
| `ListHandler/Result` | `internal` | `Commands/ListCommand.swift` |
| `ListHandler/mailboxes` | `internal` | `Commands/ListCommand.swift` |
| `ListHandler/status` | `internal` | `Commands/ListCommand.swift` |
| `ListHandler/clientBug` | `internal` | `Commands/ListCommand.swift` |
| `ListHandler/promise` | `internal` | `Commands/ListCommand.swift` |
| `ListHandler/tag` | `internal` | `Commands/ListCommand.swift` |
| `ListHandler/init(tag:promise:)` | `internal` | `Commands/ListCommand.swift` |
| `ListHandler/channelRead(context:data:)` | `internal` | `Commands/ListCommand.swift` |
| `NamespaceHandler` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceHandler/InboundIn` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceHandler/InboundOut` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceHandler/Result` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceHandler/namespaces` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceHandler/clientBug` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceHandler/promise` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceHandler/tag` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceHandler/init(tag:promise:)` | `internal` | `Commands/NamespaceCommand.swift` |
| `NamespaceHandler/channelRead(context:data:)` | `internal` | `Commands/NamespaceCommand.swift` |
| `NoopHandler` | `internal` | `Commands/NoopCommand.swift` |
| `NoopHandler/events` | `internal; private(set)` | `Commands/NoopCommand.swift` |
| `NoopHandler/InboundIn` | `internal` | `Commands/NoopCommand.swift` |
| `NoopHandler/InboundOut` | `internal` | `Commands/NoopCommand.swift` |
| `NoopHandler/Result` | `internal` | `Commands/NoopCommand.swift` |
| `NoopHandler/clientBug` | `internal` | `Commands/NoopCommand.swift` |
| `NoopHandler/promise` | `internal` | `Commands/NoopCommand.swift` |
| `NoopHandler/tag` | `internal` | `Commands/NoopCommand.swift` |
| `NoopHandler/init(tag:promise:)` | `internal` | `Commands/NoopCommand.swift` |
| `NoopHandler/channelRead(context:data:)` | `internal` | `Commands/NoopCommand.swift` |
| `SelectHandler` | `internal` | `Commands/SelectCommand.swift` |
| `SelectHandler/InboundIn` | `internal` | `Commands/SelectCommand.swift` |
| `SelectHandler/InboundOut` | `internal` | `Commands/SelectCommand.swift` |
| `SelectHandler/Result` | `internal` | `Commands/SelectCommand.swift` |
| `SelectHandler/status` | `internal` | `Commands/SelectCommand.swift` |
| `SelectHandler/clientBug` | `internal` | `Commands/SelectCommand.swift` |
| `SelectHandler/promise` | `internal` | `Commands/SelectCommand.swift` |
| `SelectHandler/tag` | `internal` | `Commands/SelectCommand.swift` |
| `SelectHandler/init(tag:promise:)` | `internal` | `Commands/SelectCommand.swift` |
| `SelectHandler/channelRead(context:data:)` | `internal` | `Commands/SelectCommand.swift` |
| `StatusHandler` | `internal` | `Commands/StatusCommand.swift` |
| `StatusHandler/status` | `internal; private(set)` | `Commands/StatusCommand.swift` |
| `StatusHandler/InboundIn` | `internal` | `Commands/StatusCommand.swift` |
| `StatusHandler/InboundOut` | `internal` | `Commands/StatusCommand.swift` |
| `StatusHandler/Result` | `internal` | `Commands/StatusCommand.swift` |
| `StatusHandler/clientBug` | `internal` | `Commands/StatusCommand.swift` |
| `StatusHandler/promise` | `internal` | `Commands/StatusCommand.swift` |
| `StatusHandler/tag` | `internal` | `Commands/StatusCommand.swift` |
| `StatusHandler/init(tag:promise:)` | `internal` | `Commands/StatusCommand.swift` |
| `StatusHandler/channelRead(context:data:)` | `internal` | `Commands/StatusCommand.swift` |
| `VoidResultHandler` | `internal` | `Commands/VoidCommand.swift` |
| `VoidResultHandler/InboundIn` | `internal` | `Commands/VoidCommand.swift` |
| `VoidResultHandler/InboundOut` | `internal` | `Commands/VoidCommand.swift` |
| `VoidResultHandler/Result` | `internal` | `Commands/VoidCommand.swift` |
| `VoidResultHandler/clientBug` | `internal` | `Commands/VoidCommand.swift` |
| `VoidResultHandler/promise` | `internal` | `Commands/VoidCommand.swift` |
| `VoidResultHandler/tag` | `internal` | `Commands/VoidCommand.swift` |
| `VoidResultHandler/init(tag:promise:)` | `internal` | `Commands/VoidCommand.swift` |
| `IdleHandler` | `internal` | `Handlers/IdleHandler.swift` |
| `IdleHandler/Continuation` | `internal` | `Handlers/IdleHandler.swift` |
| `IdleHandler/continuation` | `internal; private(set)` | `Handlers/IdleHandler.swift` |
| `IdleHandler/init(tag:promise:continuation:)` | `internal` | `Handlers/IdleHandler.swift` |
| `IdleHandler/InboundIn` | `internal` | `Handlers/IdleHandler.swift` |
| `IdleHandler/InboundOut` | `internal` | `Handlers/IdleHandler.swift` |
| `IdleHandler/Result` | `internal` | `Handlers/IdleHandler.swift` |
| `IdleHandler/clientBug` | `internal` | `Handlers/IdleHandler.swift` |
| `IdleHandler/promise` | `internal` | `Handlers/IdleHandler.swift` |
| `IdleHandler/tag` | `internal` | `Handlers/IdleHandler.swift` |
| `IdleHandler/init(tag:promise:)` | `internal` | `Handlers/IdleHandler.swift` |
| `IdleHandler/channelRead(context:data:)` | `internal` | `Handlers/IdleHandler.swift` |
| `LoggingHandler` | `internal` | `Handlers/LoggingHandler.swift` |
| `LoggingHandler/logger` | `internal` | `Handlers/LoggingHandler.swift` |
| `LoggingHandler/init(_:)` | `internal` | `Handlers/LoggingHandler.swift` |
| `LoggingHandler/InboundIn` | `internal` | `Handlers/LoggingHandler.swift` |
| `LoggingHandler/OutboundIn` | `internal` | `Handlers/LoggingHandler.swift` |
| `LoggingHandler/write(context:data:promise:)` | `internal` | `Handlers/LoggingHandler.swift` |
| `LoggingHandler/channelRead(context:data:)` | `internal` | `Handlers/LoggingHandler.swift` |
