# Public API

Declarations available to ordinary consumers importing `IMAP`.

## Topics

### Categories

- <doc:PublicAPIClient>
- <doc:PublicAPIEnums>
- <doc:PublicAPIExtensions>
- <doc:PublicAPIModels>

## Access inventory

Generated from SwiftSyntax declarations by `python3 docs/generate_imap_companion.py`. Compiler symbol graphs remain authoritative; implicit synthesized members and dependency APIs are outside this source inventory. Extensions are containers; their individual members are classified separately.

### Enums/Authentication.swift

| Declaration | Access |
| --- | --- |
| ``Authentication`` | `public` |
| ``Authentication/Mechanism`` | `public` |
| `Authentication/oauthbearer` | `public` |
| `Authentication/plain` | `public` |
| `Authentication/xoauth2` | `public` |
| ``Authentication/mechanism`` | `public` |
| ``Authentication/user`` | `public` |
| ``Authentication/description`` | `public` |
| `AuthenticationMechanism` | `public` |
| `AuthenticationMechanism/oauthBearer` | `public` |
| `AuthenticationMechanism/xoauth2` | `public` |
| `AuthenticationMechanism/description` | `public` |

### Enums/ConnectionSecurity.swift

| Declaration | Access |
| --- | --- |
| ``ConnectionSecurity`` | `public` |
| `ConnectionSecurity/startTLS` | `public` |
| `ConnectionSecurity/tls` | `public` |
| `ConnectionSecurity/none` | `public` |
| ``ConnectionSecurity/ssl`` | `public` |
| ``ConnectionSecurity/description`` | `public` |
| ``ConnectionSecurity/id`` | `public` |

### Enums/IMAPError.swift

| Declaration | Access |
| --- | --- |
| ``IMAPError`` | `public` |
| `IMAPError/alreadyConnected` | `public` |
| `IMAPError/authenticationCredentialNotFound` | `public` |
| `IMAPError/authenticationEncodingFailed` | `public` |
| `IMAPError/authenticationFailed` | `public` |
| `IMAPError/capabilityNotSupported` | `public` |
| `IMAPError/commandFailed` | `public` |
| `IMAPError/commandNotSupported` | `public` |
| `IMAPError/notConnected` | `public` |
| `IMAPError/serverDisconnected` | `public` |
| `IMAPError/timedOut` | `public` |
| `IMAPError/underlying` | `public` |
| `IMAPError/unexpectedResponse` | `public` |
| ``IMAPError/description`` | `public` |
| ``IMAPError/==(_:_:)`` | `public` |

### Enums/IdleEvent.swift

| Declaration | Access |
| --- | --- |
| ``IdleEvent`` | `public` |
| `IdleEvent/bye` | `public` |
| `IdleEvent/expunge` | `public` |
| `IdleEvent/fetch` | `public` |
| `IdleEvent/status` | `public` |

### Extensions/EmailAddress.swift

| Declaration | Access |
| --- | --- |
| `NIOIMAPCore.EmailAddressGroup` | `public` |
| `NIOIMAPCore.EmailAddressGroup/description` | `public` |
| `NIOIMAPCore.EmailAddress` | `public` |
| `NIOIMAPCore.EmailAddress/description` | `public` |

### Extensions/FetchAttribute.swift

| Declaration | Access |
| --- | --- |
| ``FetchAttribute`` | `public` |
| `[FetchAttribute]` | `public` |
| `[FetchAttribute]/complete` | `public` |
| `[FetchAttribute]/header` | `public` |
| `[FetchAttribute]/standard` | `public` |

### Extensions/Flag.swift

| Declaration | Access |
| --- | --- |
| ``Flag`` | `public` |
| `Flag` | `public` |
| `Flag/description` | `public` |

### Extensions/GmailLabel.swift

| Declaration | Access |
| --- | --- |
| ``GmailLabel`` | `public` |
| `GmailLabel` | `public` |
| `GmailLabel/description` | `public` |
| `GmailLabel/testLabels` | `public` |

### Extensions/Mailbox.swift

| Declaration | Access |
| --- | --- |
| ``Mailbox`` | `public` |
| `Mailbox` | `public` |
| `Mailbox/Attribute` | `public` |
| `Mailbox/Name` | `public` |
| `Mailbox/Path` | `public` |
| `Mailbox/Status` | `public` |
| `MailboxName` | `public` |
| `MailboxName/init(_:)` | `public` |
| `MailboxName/description` | `public` |
| `MailboxName/init(stringLiteral:)` | `public` |
| `MailboxPath` | `public` |
| `MailboxPath/lastPathComponent` | `public` |
| `MailboxPath/description` | `public` |

### Extensions/SequenceNumber.swift

| Declaration | Access |
| --- | --- |
| ``SequenceNumber`` | `public` |
| ``SequenceSet`` | `public` |
| `SequenceNumber` | `public` |
| `SequenceNumber/description` | `public` |

### Extensions/UID.swift

| Declaration | Access |
| --- | --- |
| ``UID`` | `public` |
| ``UIDSet`` | `public` |
| `UID` | `public` |
| `UID/description` | `public` |

### Handlers/LoggingHandler.swift

| Declaration | Access |
| --- | --- |
| `ByteBufferView` | `public` |
| `ByteBufferView/description` | `public` |

### IMAPClient.swift

| Declaration | Access |
| --- | --- |
| ``IMAPClient`` | `public` |
| ``IMAPClient/server`` | `public` |
| ``IMAPClient/capabilities`` | `public; private(set)` |
| ``IMAPClient/isConnected`` | `public` |
| ``IMAPClient/isIdling`` | `public` |
| ``IMAPClient/isSupported(_:)`` | `public` |
| ``IMAPClient/connect()`` | `public` |
| ``IMAPClient/disconnect()`` | `public` |
| ``IMAPClient/authenticate(_:)`` | `public` |
| ``IMAPClient/login(username:password:)`` | `public` |
| ``IMAPClient/logout()`` | `public` |
| ``IMAPClient/namespace()`` | `public` |
| ``IMAPClient/idle()`` | `public` |
| ``IMAPClient/done()`` | `public` |
| ``IMAPClient/noop()`` | `public` |
| ``IMAPClient/list(wildcard:)`` | `public` |
| ``IMAPClient/select(mailbox:)`` | `public` |
| ``IMAPClient/examine(mailbox:)`` | `public` |
| ``IMAPClient/status(mailbox:)`` | `public` |
| ``IMAPClient/expunge()`` | `public` |
| ``IMAPClient/unselect()`` | `public` |
| ``IMAPClient/create(mailbox:)`` | `public` |
| ``IMAPClient/rename(mailbox:to:)`` | `public` |
| ``IMAPClient/delete(mailbox:)`` | `public` |
| ``IMAPClient/subscribe(mailbox:)`` | `public` |
| ``IMAPClient/unsubscribe(mailbox:)`` | `public` |
| ``IMAPClient/close()`` | `public` |
| `IMAPClient/fetch(_:attributes:)` | `public` |
| `IMAPClient/fetch(_:attributes:)` | `public` |
| `IMAPClient/fetch(uid:attributes:)` | `public` |
| `IMAPClient/fetch(uid:attributes:)` | `public` |
| ``IMAPClient/init(_:logger:)`` | `public` |
| `Character` | `public` |
| `Character/delimiter` | `public` |
| `Character/wildcard` | `public` |

### Models/AuthenticationFailure.swift

| Declaration | Access |
| --- | --- |
| ``AuthenticationFailure`` | `public` |
| ``AuthenticationFailure/status`` | `public` |
| ``AuthenticationFailure/scope`` | `public` |
| ``AuthenticationFailure/schemes`` | `public` |
| ``AuthenticationFailure/openIDConfiguration`` | `public` |
| ``AuthenticationFailure/description`` | `public` |

### Models/Capability.swift

| Declaration | Access |
| --- | --- |
| ``Capability`` | `public` |
| ``Capability/condStore`` | `public` |
| ``Capability/idle`` | `public` |
| ``Capability/listExtended`` | `public` |
| ``Capability/listStatus`` | `public` |
| ``Capability/gmailExtensions`` | `public` |
| ``Capability/mailboxSpecificAppendLimit`` | `public` |
| ``Capability/objectID`` | `public` |
| ``Capability/preview`` | `public` |
| ``Capability/saslIR`` | `public` |
| ``Capability/uidPlus`` | `public` |
| ``Capability/Status`` | `public` |
| `Capability/Status/size` | `public` |
| ``Capability/Status/description`` | `public` |
| ``Capability/status(_:)`` | `public` |
| ``Capability/authenticate(_:)`` | `public` |
| ``Capability/label`` | `public` |
| ``Capability/value`` | `public` |
| ``Capability/description`` | `public` |
| ``Capability/rawValue`` | `public` |
| ``Capability/init(rawValue:)`` | `public` |

### Models/Envelope.swift

| Declaration | Access |
| --- | --- |
| ``Envelope`` | `public` |
| ``Envelope/subject`` | `public` |
| ``Envelope/date`` | `public` |
| ``Envelope/from`` | `public` |
| ``Envelope/sender`` | `public` |
| ``Envelope/reply`` | `public` |
| ``Envelope/to`` | `public` |
| ``Envelope/cc`` | `public` |
| ``Envelope/bcc`` | `public` |
| ``Envelope/inReplyTo`` | `public` |
| ``Envelope/messageID`` | `public` |
| ``Envelope/init(subject:date:from:sender:reply:to:cc:bcc:inReplyTo:messageID:)`` | `public` |

### Models/InternetMessageDate.swift

| Declaration | Access |
| --- | --- |
| ``InternetMessageDate`` | `public` |
| ``InternetMessageDate/date`` | `public` |
| ``InternetMessageDate/timeZone`` | `public` |
| ``InternetMessageDate/init(_:timeZone:)`` | `public` |
| ``InternetMessageDate/description`` | `public` |
| `RFC822DateFormatter` | `public` |
| `RFC822DateFormatter/string(from:)` | `public` |
| `RFC822DateFormatter/internetMessageDate(from:)` | `public` |

### Models/Message.swift

| Declaration | Access |
| --- | --- |
| ``MessageSet`` | `public` |
| ``Message`` | `public` |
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
| ``Message/init(body:emailID:envelope:flags:gmailLabels:gmailMessageID:gmailThreadID:internalDate:threadID:uid:)`` | `public` |
| `Message` | `public` |
| ``Message/Component`` | `public` |
| `Message/Component/bodyPart` | `public` |
| `Message/Component/bodyStructure` | `public` |
| `Message/Component/emailID` | `public` |
| `Message/Component/envelope` | `public` |
| `Message/Component/flags` | `public` |
| `Message/Component/gmailLabels` | `public` |
| `Message/Component/gmailMessageID` | `public` |
| `Message/Component/gmailThreadID` | `public` |
| `Message/Component/internalDate` | `public` |
| `Message/Component/threadID` | `public` |
| `Message/Component/uid` | `public` |
| ``Message/Component/description`` | `public` |
| ``Message/Component/==(_:_:)`` | `public` |
| ``Message/Component/id`` | `public` |
| `MessageSet` | `public` |
| `MessageSet/messages` | `public` |

### Models/Namespace.swift

| Declaration | Access |
| --- | --- |
| ``Namespace`` | `public` |
| ``Namespace/Scope`` | `public` |
| `Namespace/Scope/user, shared, other` | `public` |
| ``Namespace/Scope/description`` | `public` |
| ``Namespace/scope`` | `public` |
| ``Namespace/delimiter`` | `public` |
| ``Namespace/prefix`` | `public` |
| ``Namespace/init(_:delimiter:prefix:)`` | `public` |

### Models/Server.swift

| Declaration | Access |
| --- | --- |
| ``Server`` | `public` |
| ``Server/connectionSecurity`` | `public` |
| ``Server/authentication`` | `public` |
| ``Server/hostname`` | `public` |
| ``Server/port`` | `public` |
| ``Server/init(_:authentication:hostname:port:)`` | `public` |
| ``Server/description`` | `public` |
