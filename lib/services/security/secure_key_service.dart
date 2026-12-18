import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Holds the random 256-bit key that encrypts the on-device database.
///
/// The key is created on this device, never leaves it, and is never written
/// into backups or exports. Deleting it makes the database file permanently
/// unreadable (crypto-shredding).
abstract class DeviceKeyStore {
  /// The stored key, or null if none exists yet.
  Future<Uint8List?> readDatabaseKey();

  /// Generates, stores and read-back-verifies a new key. Throws if a key
  /// already exists so an existing key can never be overwritten by mistake.
  Future<Uint8List> createDatabaseKey();

  /// Permanently deletes the key.
  Future<void> deleteDatabaseKey();
}

class KeyStoreException implements Exception {
  const KeyStoreException(this.reason);

  final String reason;

  @override
  String toString() => 'KeyStoreException: $reason';
}

/// Platform key storage:
///
/// * **Android**: flutter_secure_storage's default cipher. A non-exportable
///   RSA-OAEP key in the Android Keystore wraps an AES-256-GCM key that
///   encrypts the stored value. The AES-Keystore mode is deliberately not
///   used: it requires biometric/PIN authentication on every read and is
///   permanently invalidated when a new fingerprint is enrolled, which would
///   lock people out of their own data. Whether the Keystore key is
///   hardware-backed depends on the device and is not assumed.
/// * **iOS**: Keychain item with `first_unlock_this_device` accessibility
///   and `synchronizable: false`, so it never syncs to iCloud Keychain and
///   is never restored onto another device.
///
/// `resetOnError` is off: by default the plugin silently deletes everything
/// it stores after any decryption error, which would destroy the database
/// key. Errors are surfaced instead.
class SecureDeviceKeyStore implements DeviceKeyStore {
  SecureDeviceKeyStore({
    FlutterSecureStorage? storage,
    this.keyName = defaultKeyName,
  }) : _storage =
           storage ??
           const FlutterSecureStorage(aOptions: _android, iOptions: _ios);

  static const _android = AndroidOptions(resetOnError: false);
  static const _ios = IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
    synchronizable: false,
  );

  static const defaultKeyName = 'flowsafe.database_key.v1';
  static const keyLength = 32;

  final FlutterSecureStorage _storage;

  /// Storage entry name. Only tests use a different one, so they can never
  /// touch the app's real key.
  final String keyName;

  @override
  Future<Uint8List?> readDatabaseKey() async {
    final String? encoded;
    try {
      encoded = await _storage.read(key: keyName);
    } catch (e) {
      throw KeyStoreException('read failed (${e.runtimeType})');
    }
    if (encoded == null) return null;
    final bytes = base64Decode(encoded);
    if (bytes.length != keyLength) {
      throw const KeyStoreException('stored key has the wrong length');
    }
    return bytes;
  }

  @override
  Future<Uint8List> createDatabaseKey() async {
    if (await readDatabaseKey() != null) {
      throw const KeyStoreException('a key already exists');
    }
    final key = generateKey();
    try {
      await _storage.write(key: keyName, value: base64Encode(key));
    } catch (e) {
      throw KeyStoreException('write failed (${e.runtimeType})');
    }
    final check = await readDatabaseKey();
    if (check == null || !_equal(check, key)) {
      throw const KeyStoreException('key did not read back correctly');
    }
    return key;
  }

  @override
  Future<void> deleteDatabaseKey() => _storage.delete(key: keyName);

  static Uint8List generateKey() {
    final r = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(keyLength, (_) => r.nextInt(256)),
    );
  }

  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

/// Test double with the same contract.
class InMemoryDeviceKeyStore implements DeviceKeyStore {
  InMemoryDeviceKeyStore();

  /// Starts with a key, like a device whose database is already open.
  InMemoryDeviceKeyStore.withKey() : _key = SecureDeviceKeyStore.generateKey();

  Uint8List? _key;

  @override
  Future<Uint8List?> readDatabaseKey() async => _key;

  @override
  Future<Uint8List> createDatabaseKey() async {
    if (_key != null) throw const KeyStoreException('a key already exists');
    return _key = SecureDeviceKeyStore.generateKey();
  }

  @override
  Future<void> deleteDatabaseKey() async => _key = null;
}
