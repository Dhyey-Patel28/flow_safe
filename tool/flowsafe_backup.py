#!/usr/bin/env python3
"""Independent reference implementation of the FlowSafe `.flowsafe` format.

Built only on the `cryptography` (pyca) package, which wraps OpenSSL, so it
shares no code with the app's Dart implementation. Used to:

* decrypt a backup made by the app:  decrypt FILE  (prints the JSON)
* create a backup the app must open: encrypt JSON_FILE OUT_FILE
* generate test vectors for the Dart tests: vectors OUT_DIR

The password is read from the FLOWSAFE_PASSWORD environment variable or
prompted for, so it never appears in shell history.

See docs/backup-format.md for the format.
"""

import getpass
import json
import os
import struct
import sys

from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.kdf.argon2 import Argon2id

MAGIC = b"FLOWSAFE"
VERSION = 1
KDF_ARGON2ID = 1
CIPHER_AES256GCM = 1
DEFAULT_MEMORY_KIB = 65536
DEFAULT_PASSES = 3
DEFAULT_LANES = 1


class BackupError(Exception):
    pass


def derive_key(password: bytes, salt: bytes, memory_kib: int, passes: int, lanes: int) -> bytes:
    return Argon2id(
        salt=salt, length=32, iterations=passes, lanes=lanes, memory_cost=memory_kib
    ).derive(password)


def build_header(memory_kib, passes, lanes, salt, nonce):
    return (
        MAGIC
        + bytes([VERSION, KDF_ARGON2ID])
        + struct.pack(">II", memory_kib, passes)
        + bytes([lanes, len(salt)])
        + salt
        + bytes([CIPHER_AES256GCM, len(nonce)])
        + nonce
    )


def encrypt(payload: bytes, password: str, memory_kib=DEFAULT_MEMORY_KIB,
            passes=DEFAULT_PASSES, lanes=DEFAULT_LANES, salt=None, nonce=None) -> bytes:
    salt = salt or os.urandom(16)
    nonce = nonce or os.urandom(12)
    header = build_header(memory_kib, passes, lanes, salt, nonce)
    key = derive_key(password.encode("utf-8"), salt, memory_kib, passes, lanes)
    return header + AESGCM(key).encrypt(nonce, payload, header)


def decrypt(data: bytes, password: str) -> bytes:
    if data[:8] != MAGIC:
        raise BackupError("not a FlowSafe backup")
    if len(data) < 20:
        raise BackupError("damaged")
    version, kdf = data[8], data[9]
    if version != VERSION or kdf != KDF_ARGON2ID:
        raise BackupError("unsupported version or key source")
    memory_kib, passes = struct.unpack(">II", data[10:18])
    lanes, salt_len = data[18], data[19]
    if not (8192 <= memory_kib <= 262144 and 1 <= passes <= 10 and 1 <= lanes <= 8 and salt_len == 16):
        raise BackupError("damaged (parameters out of bounds)")
    pos = 20 + salt_len
    salt = data[20:pos]
    if len(data) < pos + 2 or data[pos] != CIPHER_AES256GCM or data[pos + 1] != 12:
        raise BackupError("damaged or unsupported cipher")
    nonce = data[pos + 2:pos + 14]
    header = data[:pos + 14]
    key = derive_key(password.encode("utf-8"), salt, memory_kib, passes, lanes)
    try:
        return AESGCM(key).decrypt(nonce, data[pos + 14:], header)
    except Exception as exc:  # InvalidTag
        raise BackupError("wrong password, or the file is damaged") from exc


def _password() -> str:
    return os.environ.get("FLOWSAFE_PASSWORD") or getpass.getpass("Backup password: ")


def write_vectors(out_dir: str) -> None:
    """Deterministic vectors: fixed inputs, outputs computed by pyca/OpenSSL."""
    os.makedirs(out_dir, exist_ok=True)
    argon_cases = []
    for pw, salt, m, t, p in [
        ("correct horse battery staple", bytes(range(16)), 65536, 3, 1),
        ("pässwörd ✓ 🌸", bytes([0xA5] * 16), 8192, 1, 1),
        ("short", bytes(range(16, 32)), 19456, 2, 1),
        ("lanes", bytes([7] * 16), 8192, 2, 4),
    ]:
        argon_cases.append({
            "password": pw, "salt": salt.hex(), "memoryKiB": m, "passes": t, "lanes": p,
            "key": derive_key(pw.encode("utf-8"), salt, m, t, p).hex(),
        })
    key = bytes(range(32))
    nonce = bytes(range(100, 112))
    aad = b"FLOWSAFE header bytes"
    pt = "Flow: heavy · pain 6 · note: cramps 🌸".encode("utf-8")
    gcm = {"key": key.hex(), "nonce": nonce.hex(), "aad": aad.hex(), "plaintext": pt.hex(),
           "ciphertextAndTag": AESGCM(key).encrypt(nonce, pt, aad).hex()}
    with open(os.path.join(out_dir, "vectors.json"), "w", encoding="utf-8") as f:
        json.dump({"generatedBy": "pyca cryptography (OpenSSL)", "argon2id": argon_cases, "aes256gcm": gcm},
                  f, indent=2, ensure_ascii=False)

    sample = {
        "format": "flowsafe-data", "version": 1, "exportedAt": "2026-11-02T10:00:00.000Z",
        "settings": {"notificationPrivacyMode": "helpful", "onboardingCompleted": True},
        "dayLogs": [
            {"id": "py-1", "date": "2026-01-05", "flow": "heavy", "pain": 6, "note": "made by the Python tool",
             "createdAt": "2026-01-05T08:00:00.000Z", "updatedAt": "2026-01-05T08:00:00.000Z"},
            {"id": "py-2", "date": "2026-01-06", "flow": None, "pain": None, "note": "note only, flow unknown",
             "createdAt": "2026-01-06T08:00:00.000Z", "updatedAt": "2026-01-06T09:30:00.000Z"},
        ],
        "symptomLogs": [{"id": "py-s1", "date": "2026-01-05", "symptomId": "headache", "severity": 2, "note": None}],
    }
    payload = json.dumps(sample, ensure_ascii=False).encode("utf-8")
    with open(os.path.join(out_dir, "python_made.flowsafe"), "wb") as f:
        f.write(encrypt(payload, "correct horse battery staple"))
    with open(os.path.join(out_dir, "python_made_payload.json"), "wb") as f:
        f.write(payload)


def main(argv):
    if len(argv) >= 3 and argv[1] == "decrypt":
        with open(argv[2], "rb") as f:
            # Write raw UTF-8 bytes so notes with any characters print on every OS.
            sys.stdout.buffer.write(decrypt(f.read(), _password()))
    elif len(argv) >= 4 and argv[1] == "encrypt":
        with open(argv[2], "rb") as f:
            payload = f.read()
        with open(argv[3], "wb") as f:
            f.write(encrypt(payload, _password()))
    elif len(argv) >= 3 and argv[1] == "vectors":
        write_vectors(argv[2])
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv))
    except BackupError as e:
        print(f"error: {e}", file=sys.stderr)
        sys.exit(1)
