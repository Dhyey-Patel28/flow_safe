# FlowSafe backup format (`.flowsafe`, version 1)

A `.flowsafe` file is a password-protected copy of everything a person has
recorded in FlowSafe. It is designed so that it can be opened **without**
FlowSafe: [`tool/flowsafe_backup.py`](../tool/flowsafe_backup.py) is an
independent reference implementation built on the `cryptography` (pyca)
library.

FlowSafe never stores the password, and the backup never contains the
on-device database key. A forgotten password cannot be recovered.

## Algorithms

| Purpose | Algorithm | Parameters (v1 defaults) |
| --- | --- | --- |
| Password → key | Argon2id (RFC 9106, version 0x13) | 64 MiB memory, 3 passes, 1 lane, 16-byte random salt, 32-byte output |
| Encryption + integrity | AES-256-GCM (NIST SP 800-38D) | 12-byte random nonce, 16-byte tag |

The password is used as its UTF-8 bytes, exactly as typed. Every backup gets a
fresh salt and nonce, so the same password never produces the same key twice.

## Layout

All integers are big-endian.

| Offset | Size | Field |
| --- | --- | --- |
| 0 | 8 | Magic: ASCII `FLOWSAFE` |
| 8 | 1 | Format version: `1` |
| 9 | 1 | Key source: `1` = Argon2id from a password |
| 10 | 4 | Argon2id memory in KiB |
| 14 | 4 | Argon2id passes |
| 18 | 1 | Argon2id lanes |
| 19 | 1 | Salt length `S` (16) |
| 20 | S | Salt |
| 20+S | 1 | Cipher: `1` = AES-256-GCM |
| 21+S | 1 | Nonce length `N` (12) |
| 22+S | N | Nonce |
| 22+S+N | … | Ciphertext followed by the 16-byte GCM tag |

The **header** (every byte before the ciphertext) is passed to AES-GCM as
associated data, so changing any parameter, the salt or the nonce makes
decryption fail instead of silently weakening the file.

Readers reject files whose Argon2id parameters are outside safe bounds
(memory 8–256 MiB, 1–10 passes, 1–8 lanes) before running the KDF, so a
crafted file cannot make the app allocate unbounded memory.

Key source `2` is reserved for FlowSafe's private *recovery snapshots*
(taken automatically before a restore). They are encrypted with a key
derived from the device's database key using HKDF-SHA256, live only in
app-private storage, and cannot be opened on any other device.

## Errors

AES-GCM cannot tell a wrong password from a damaged file: both fail tag
verification. FlowSafe therefore reports:

* **Not a FlowSafe backup**: magic bytes missing.
* **Made by a newer FlowSafe**: unknown version, key source or cipher.
* **Damaged**: header truncated or parameters out of bounds.
* **Wrong password, or the file is damaged**: tag verification failed.

## Payload

The decrypted payload is UTF-8 JSON, identical to FlowSafe's plain JSON
export:

```json
{
  "format": "flowsafe-data",
  "version": 1,
  "exportedAt": "2026-11-02T10:00:00.000Z",
  "settings": { "notificationPrivacyMode": "private", "onboardingCompleted": true },
  "dayLogs": [
    {
      "id": "3f2a…",
      "date": "2026-03-01",
      "flow": "heavy",
      "pain": 6,
      "note": "cramps",
      "createdAt": "2026-03-01T08:12:00.000Z",
      "updatedAt": "2026-03-01T08:12:00.000Z"
    }
  ],
  "symptomLogs": []
}
```

* `date` is a calendar day (`YYYY-MM-DD`), never a timestamp.
* `flow` is one of `none`, `spotting`, `light`, `medium`, `heavy`,
  `very_heavy`, or `null` when only pain or a note was recorded.
* `pain` is 1–10 or `null`.
* `createdAt` / `updatedAt` are UTC ISO-8601 instants.

On import every field is validated before anything on the device changes.
