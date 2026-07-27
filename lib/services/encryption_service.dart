import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/foundation.dart';

/// Client-side AES-256-GCM encryption.
/// Key is derived from the space code via PBKDF2-HMAC-SHA256 (100k
/// iterations) so only people who know the code can decrypt the data, and
/// so a leaked ciphertext can't be brute-forced with a single SHA-256 pass
/// over the (short, low-entropy) space code.
/// GCM also authenticates the ciphertext, so tampered data fails to decrypt
/// instead of silently producing garbage plaintext.
/// Firestore will only ever store ciphertext — never plain text.
class EncryptionService {
  static const _pbkdf2Iterations = 100000;
  static const _keyLengthBytes = 32; // AES-256
  static const _gcmNonceLengthBytes = 12;

  // PBKDF2 is deliberately slow; cache derived keys per space code so
  // repeated encrypt/decrypt calls within a session don't re-pay the cost.
  static final _keyCache = <String, Uint8List>{};

  late final enc.Encrypter _encrypter;

  EncryptionService(String spaceCode) {
    final keyBytes = _keyCache.putIfAbsent(
      spaceCode,
      () => _deriveKey(spaceCode),
    );
    _encrypter = enc.Encrypter(
      enc.AES(enc.Key(keyBytes), mode: enc.AESMode.gcm),
    );
  }

  static Uint8List _deriveKey(String password) {
    // PBKDF2-HMAC-SHA256, single block (32-byte output == one SHA-256
    // block, so no block-concatenation is needed for a 256-bit key).
    final hmac = Hmac(sha256, utf8.encode(password));
    final salt = utf8.encode('two_truths:v1:$password');
    var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final t = Uint8List.fromList(u);
    for (var i = 1; i < _pbkdf2Iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < t.length; j++) {
        t[j] ^= u[j];
      }
    }
    return t.sublist(0, _keyLengthBytes);
  }

  /// Encrypt a plain text string → base64 encoded "iv:ciphertext"
  String encrypt(String plainText) {
    final iv = enc.IV.fromSecureRandom(_gcmNonceLengthBytes);
    final encrypted = _encrypter.encrypt(plainText, iv: iv);
    return '${base64.encode(iv.bytes)}:${encrypted.base64}';
  }

  /// Decrypt a "iv:ciphertext" string → original plain text.
  /// Returns a user-visible placeholder (never the raw ciphertext or a
  /// stack trace) if decryption fails — e.g. data written under a different
  /// space code, or corrupted/tampered ciphertext caught by GCM's
  /// authentication tag.
  String decrypt(String encryptedText) {
    try {
      final parts = encryptedText.split(':');
      if (parts.length != 2) throw const FormatException('bad ciphertext shape');
      final iv = enc.IV(Uint8List.fromList(base64.decode(parts[0])));
      final encrypted = enc.Encrypted.fromBase64(parts[1]);
      return _encrypter.decrypt(encrypted, iv: iv);
    } catch (e) {
      if (kDebugMode) debugPrint('EncryptionService.decrypt failed: $e');
      return '[unable to decrypt]';
    }
  }

  String encryptField(String value) => value.isEmpty ? '' : encrypt(value);
  String decryptField(String value) => value.isEmpty ? '' : decrypt(value);
}