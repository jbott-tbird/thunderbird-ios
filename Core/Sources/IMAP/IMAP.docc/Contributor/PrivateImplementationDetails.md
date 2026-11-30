# Private Implementation Details

Private and file-private state, helpers, and restricted setters. Choose the private extraction profile to include their symbol pages.

## Topics

### Categories

- <doc:PrivateImplementationDetailsClient>

## Access inventory

Generated from SwiftSyntax declarations by `python3 docs/generate_imap_companion.py`. Compiler symbol graphs remain authoritative; implicit synthesized members and dependency APIs are outside this source inventory. Extensions are containers; their individual members are classified separately.

### Commands/AuthenticateCommand.swift

| Declaration | Access |
| --- | --- |
| ``AuthenticateHandler/capabilities`` | `internal; private(set)` |
| ``AuthenticateHandler/failure`` | `internal; private(set)` |
| `AuthenticateHandler/challengeResponse` | `private` |

### Commands/FetchCommand.swift

| Declaration | Access |
| --- | --- |
| `FetchHandler/streaming` | `private` |
| `FetchHandler/sequenceNumber` | `private` |
| `FetchHandler/components` | `private` |

### Commands/NamespaceCommand.swift

| Declaration | Access |
| --- | --- |
| `Namespace` | `private` |
| `Namespace/init(_:description:)` | `fileprivate` |
| `NamespaceDescription` | `private` |
| `NamespaceDescription/prefix` | `fileprivate` |

### Commands/NoopCommand.swift

| Declaration | Access |
| --- | --- |
| ``NoopHandler/events`` | `internal; private(set)` |
| `NoopHandler/components` | `private` |
| `NoopHandler/sequenceNumber` | `private` |
| `NoopHandler/status` | `private` |
| `MailboxStatus` | `private` |
| `MailboxStatus/isEmpty` | `fileprivate` |

### Commands/StatusCommand.swift

| Declaration | Access |
| --- | --- |
| ``StatusHandler/status`` | `internal; private(set)` |

### Enums/Authentication.swift

| Declaration | Access |
| --- | --- |
| `String` | `private` |
| `String/saslName` | `fileprivate` |

### Handlers/IdleHandler.swift

| Declaration | Access |
| --- | --- |
| ``IdleHandler/continuation`` | `internal; private(set)` |
| `IdleHandler/components` | `private` |
| `IdleHandler/sequenceNumber` | `private` |

### Helpers/ServerMessageDateFormatter.swift

| Declaration | Access |
| --- | --- |
| `ServerMessageDateFormatter/formatter` | `private` |

### IMAPClient.swift

| Declaration | Access |
| --- | --- |
| ``IMAPClient/capabilities`` | `public; private(set)` |
| `IMAPClient/execute(command:)` | `private` |
| `IMAPClient/idleStart()` | `private` |
| `IMAPClient/idleDone()` | `private` |
| `IMAPClient/refreshCapabilities()` | `private` |
| `IMAPClient/resetInactiveChannel()` | `private` |
| `IMAPClient/merge(capabilities:)` | `private` |
| `IMAPClient/idleHandler` | `private` |
| `IMAPClient/channel` | `private` |
| `IMAPClient/count` | `private` |
| `IMAPClient/group` | `private` |
| `IMAPClient/logger` | `private` |
| `ClientBootstrap` | `private` |
| `ClientBootstrap/bootstrap(server:logger:group:)` | `fileprivate` |
| `NIOSSLContext` | `private` |
| `NIOSSLContext/ssl` | `fileprivate` |
| `TLSClientHandler(serverHostname:)` | `private` |
| `ResponseParser.Options` | `private` |
| `ResponseParser.Options/max` | `fileprivate` |

### Models/AuthenticationFailure.swift

| Declaration | Access |
| --- | --- |
| `AuthenticationFailure/CodingKeys` | `private` |
| `AuthenticationFailure/CodingKeys/status, scope, schemes` | `private` |
| `AuthenticationFailure/CodingKeys/openIDConfiguration` | `private` |

### Models/Capability.swift

| Declaration | Access |
| --- | --- |
| `Capability/components` | `private` |
| `NIOIMAPCore.Capability` | `private` |
| `NIOIMAPCore.Capability/rawValue` | `fileprivate` |

### Models/Message.swift

| Declaration | Access |
| --- | --- |
| ``Message/body`` | `public; fileprivate(set)` |
| ``Message/emailID`` | `public; fileprivate(set)` |
| ``Message/envelope`` | `public; fileprivate(set)` |
| ``Message/flags`` | `public; fileprivate(set)` |
| ``Message/gmailLabels`` | `public; fileprivate(set)` |
| ``Message/gmailMessageID`` | `public; fileprivate(set)` |
| ``Message/gmailThreadID`` | `public; fileprivate(set)` |
| ``Message/internalDate`` | `public; fileprivate(set)` |
| ``Message/threadID`` | `public; fileprivate(set)` |
| ``Message/uid`` | `public; fileprivate(set)` |
| `String` | `private` |
| `String/init(threadID:)` | `fileprivate` |
