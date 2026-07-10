import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;

/// Client-side AES-256 encryption.
/// Key is derived from the space code using SHA-256 so only
/// people who know the code can decrypt the data.
/// Firestore will only ever store ciphertext — never plain text.
class EncryptionService {
  late final enc.Encrypter _encrypter;

  EncryptionService(String spaceCode) {
    final keyBytes = sha256.convert(utf8.encode(spaceCode)).bytes;
    final key = enc.Key(Uint8List.fromList(keyBytes));
    _encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
  }

  /// Encrypt a plain text string → base64 encoded "iv:ciphertext"
  String encrypt(String plainText) {
    final iv = enc.IV.fromSecureRandom(16);
    final encrypted = _encrypter.encrypt(plainText, iv: iv);
    return '${base64.encode(iv.bytes)}:${encrypted.base64}';
  }

  /// Decrypt a "iv:ciphertext" string → original plain text
  String decrypt(String encryptedText) {
    try {
      final parts = encryptedText.split(':');
      if (parts.length != 2) return encryptedText;
      final iv = enc.IV(Uint8List.fromList(base64.decode(parts[0])));
      final encrypted = enc.Encrypted.fromBase64(parts[1]);
      return _encrypter.decrypt(encrypted, iv: iv);
    } catch (e) {
      return encryptedText;
    }
  }

  String encryptField(String value) => value.isEmpty ? '' : encrypt(value);
  String decryptField(String value) => value.isEmpty ? '' : decrypt(value);
}