# ``IMAP``

Access server mailboxes and messages, and trace the implementation behind the public Swift API.

## Overview

Start with ``IMAPClient`` for consumer operations. The contributor view also includes internal commands and private transport/state helpers without changing their Swift access levels. Declaration-attached usage and access notices are visible in Documentation Preview. Long walkthroughs live in linked articles and at the bottom of their Swift files.

The access inventories classify each explicitly written member separately. A public type does not make its unannotated members public. Restricted setters are listed under Private Implementation Details as well as on their readable property.

See <doc:ContributorWorkflow> for extraction profiles, scope, and validation. Internal extraction omits private/file-private symbols; use the private profile for the full contributor view.

## Topics

- <doc:PublicAPI>

- <doc:InternalImplementation>

- <doc:PrivateImplementationDetails>

### Contributor workflow

- <doc:ContributorWorkflow>
