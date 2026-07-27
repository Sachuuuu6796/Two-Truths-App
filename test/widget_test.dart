import 'package:flutter_test/flutter_test.dart';
import 'package:two_truths/services/encryption_service.dart';

void main() {
  test('EncryptionService round-trips a value under a given space code', () {
    final enc = EncryptionService('ABC-123');
    final cipher = enc.encryptField('hello');
    expect(cipher, isNot('hello'));
    expect(enc.decryptField(cipher), 'hello');
  });

  test('EncryptionService cannot decrypt with the wrong space code', () {
    final cipher = EncryptionService('ABC-123').encryptField('secret note');
    final wrong = EncryptionService('XYZ-999').decryptField(cipher);
    expect(wrong, isNot('secret note'));
  });
}
