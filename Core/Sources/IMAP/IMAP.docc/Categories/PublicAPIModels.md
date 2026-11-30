# Models

Public API symbols in the Models category.

## Topics

### Types

- ``AuthenticationFailure``
- ``Capability``
- ``Envelope``
- ``InternetMessageDate``
- ``MessageSet``
- ``Message``
- ``Namespace``
- ``Server``

## Access inventory

| Declaration | Access | Source |
| --- | --- | --- |
| `AuthenticationFailure` | `public` | `Models/AuthenticationFailure.swift` |
| `AuthenticationFailure/status` | `public` | `Models/AuthenticationFailure.swift` |
| `AuthenticationFailure/scope` | `public` | `Models/AuthenticationFailure.swift` |
| `AuthenticationFailure/schemes` | `public` | `Models/AuthenticationFailure.swift` |
| `AuthenticationFailure/openIDConfiguration` | `public` | `Models/AuthenticationFailure.swift` |
| `AuthenticationFailure/description` | `public` | `Models/AuthenticationFailure.swift` |
| `Capability` | `public` | `Models/Capability.swift` |
| `Capability/condStore` | `public` | `Models/Capability.swift` |
| `Capability/idle` | `public` | `Models/Capability.swift` |
| `Capability/listExtended` | `public` | `Models/Capability.swift` |
| `Capability/listStatus` | `public` | `Models/Capability.swift` |
| `Capability/gmailExtensions` | `public` | `Models/Capability.swift` |
| `Capability/mailboxSpecificAppendLimit` | `public` | `Models/Capability.swift` |
| `Capability/objectID` | `public` | `Models/Capability.swift` |
| `Capability/preview` | `public` | `Models/Capability.swift` |
| `Capability/saslIR` | `public` | `Models/Capability.swift` |
| `Capability/uidPlus` | `public` | `Models/Capability.swift` |
| `Capability/Status` | `public` | `Models/Capability.swift` |
| `Capability/Status/size` | `public` | `Models/Capability.swift` |
| `Capability/Status/description` | `public` | `Models/Capability.swift` |
| `Capability/status(_:)` | `public` | `Models/Capability.swift` |
| `Capability/authenticate(_:)` | `public` | `Models/Capability.swift` |
| `Capability/label` | `public` | `Models/Capability.swift` |
| `Capability/value` | `public` | `Models/Capability.swift` |
| `Capability/description` | `public` | `Models/Capability.swift` |
| `Capability/rawValue` | `public` | `Models/Capability.swift` |
| `Capability/init(rawValue:)` | `public` | `Models/Capability.swift` |
| `Envelope` | `public` | `Models/Envelope.swift` |
| `Envelope/subject` | `public` | `Models/Envelope.swift` |
| `Envelope/date` | `public` | `Models/Envelope.swift` |
| `Envelope/from` | `public` | `Models/Envelope.swift` |
| `Envelope/sender` | `public` | `Models/Envelope.swift` |
| `Envelope/reply` | `public` | `Models/Envelope.swift` |
| `Envelope/to` | `public` | `Models/Envelope.swift` |
| `Envelope/cc` | `public` | `Models/Envelope.swift` |
| `Envelope/bcc` | `public` | `Models/Envelope.swift` |
| `Envelope/inReplyTo` | `public` | `Models/Envelope.swift` |
| `Envelope/messageID` | `public` | `Models/Envelope.swift` |
| `Envelope/init(subject:date:from:sender:reply:to:cc:bcc:inReplyTo:messageID:)` | `public` | `Models/Envelope.swift` |
| `InternetMessageDate` | `public` | `Models/InternetMessageDate.swift` |
| `InternetMessageDate/date` | `public` | `Models/InternetMessageDate.swift` |
| `InternetMessageDate/timeZone` | `public` | `Models/InternetMessageDate.swift` |
| `InternetMessageDate/init(_:timeZone:)` | `public` | `Models/InternetMessageDate.swift` |
| `InternetMessageDate/description` | `public` | `Models/InternetMessageDate.swift` |
| `RFC822DateFormatter` | `public` | `Models/InternetMessageDate.swift` |
| `RFC822DateFormatter/string(from:)` | `public` | `Models/InternetMessageDate.swift` |
| `RFC822DateFormatter/internetMessageDate(from:)` | `public` | `Models/InternetMessageDate.swift` |
| `MessageSet` | `public` | `Models/Message.swift` |
| `Message` | `public` | `Models/Message.swift` |
| `Message/body` | `public; fileprivate(set)` | `Models/Message.swift` |
| `Message/emailID` | `public; fileprivate(set)` | `Models/Message.swift` |
| `Message/envelope` | `public; fileprivate(set)` | `Models/Message.swift` |
| `Message/flags` | `public; fileprivate(set)` | `Models/Message.swift` |
| `Message/gmailLabels` | `public; fileprivate(set)` | `Models/Message.swift` |
| `Message/gmailMessageID` | `public; fileprivate(set)` | `Models/Message.swift` |
| `Message/gmailThreadID` | `public; fileprivate(set)` | `Models/Message.swift` |
| `Message/internalDate` | `public; fileprivate(set)` | `Models/Message.swift` |
| `Message/threadID` | `public; fileprivate(set)` | `Models/Message.swift` |
| `Message/uid` | `public; fileprivate(set)` | `Models/Message.swift` |
| `Message/init(body:emailID:envelope:flags:gmailLabels:gmailMessageID:gmailThreadID:internalDate:threadID:uid:)` | `public` | `Models/Message.swift` |
| `Message` | `public` | `Models/Message.swift` |
| `Message/Component` | `public` | `Models/Message.swift` |
| `Message/Component/bodyPart` | `public` | `Models/Message.swift` |
| `Message/Component/bodyStructure` | `public` | `Models/Message.swift` |
| `Message/Component/emailID` | `public` | `Models/Message.swift` |
| `Message/Component/envelope` | `public` | `Models/Message.swift` |
| `Message/Component/flags` | `public` | `Models/Message.swift` |
| `Message/Component/gmailLabels` | `public` | `Models/Message.swift` |
| `Message/Component/gmailMessageID` | `public` | `Models/Message.swift` |
| `Message/Component/gmailThreadID` | `public` | `Models/Message.swift` |
| `Message/Component/internalDate` | `public` | `Models/Message.swift` |
| `Message/Component/threadID` | `public` | `Models/Message.swift` |
| `Message/Component/uid` | `public` | `Models/Message.swift` |
| `Message/Component/description` | `public` | `Models/Message.swift` |
| `Message/Component/==(_:_:)` | `public` | `Models/Message.swift` |
| `Message/Component/id` | `public` | `Models/Message.swift` |
| `MessageSet` | `public` | `Models/Message.swift` |
| `MessageSet/messages` | `public` | `Models/Message.swift` |
| `Namespace` | `public` | `Models/Namespace.swift` |
| `Namespace/Scope` | `public` | `Models/Namespace.swift` |
| `Namespace/Scope/user, shared, other` | `public` | `Models/Namespace.swift` |
| `Namespace/Scope/description` | `public` | `Models/Namespace.swift` |
| `Namespace/scope` | `public` | `Models/Namespace.swift` |
| `Namespace/delimiter` | `public` | `Models/Namespace.swift` |
| `Namespace/prefix` | `public` | `Models/Namespace.swift` |
| `Namespace/init(_:delimiter:prefix:)` | `public` | `Models/Namespace.swift` |
| `Server` | `public` | `Models/Server.swift` |
| `Server/connectionSecurity` | `public` | `Models/Server.swift` |
| `Server/authentication` | `public` | `Models/Server.swift` |
| `Server/hostname` | `public` | `Models/Server.swift` |
| `Server/port` | `public` | `Models/Server.swift` |
| `Server/init(_:authentication:hostname:port:)` | `public` | `Models/Server.swift` |
| `Server/description` | `public` | `Models/Server.swift` |
