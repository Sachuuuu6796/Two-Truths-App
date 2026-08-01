# Play Console Data Safety form — reference

Answers to paste into Play Console → App content → Data safety.
Must stay consistent with [PRIVACY_POLICY.md](PRIVACY_POLICY.md).

## Data collection and security

- Does your app collect or share any of the required user data types? **Yes**
- Is all user data encrypted in transit? **Yes** (Firebase uses TLS)
- Do you provide a way for users to request data deletion? **Yes** — contact
  mcraneorigami@gmail.com; deleted within 30 days (see Privacy Policy).

## Data types declared

| Category | Type | Collected | Shared | Purpose | Required/Optional |
|---|---|---|---|---|---|
| Personal info | Name | Yes | No | Account management, App functionality | Required |
| Personal info | Email address | Yes | No | Account management, App functionality | Required |
| Personal info | User IDs | Yes | No | Account management, App functionality | Required |
| App activity | Other user-generated content (journal entries: category, type, note) | Yes | No | App functionality | Required |

All other categories (financial, location, photos/videos, contacts, messages,
health, web browsing, app info/performance, device IDs, etc.) — **not collected**.

## Journal entries — encryption detail

- Processed ephemerally? **No** (stored in Firestore)
- Encrypted at rest? **Yes**
- Can the developer decrypt it? **No** — encrypted client-side (PBKDF2 +
  AES-GCM) with a key derived from the space's private code before upload.
  Only members of that space can decrypt it.

## Privacy policy URL

https://sachuuuu6796.github.io/legal/
