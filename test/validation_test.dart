import 'package:barcode_wizard/core/validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validation and barcode normalization', () {
    test('valid emails pass, invalid ones fail', () {
      expect(Validation.isValidEmail('user@example.com'), isTrue);
      expect(Validation.isValidEmail('first.last+tag@example.co.uk'), isTrue);
      expect(Validation.isValidEmail('not-an-email'), isFalse);
      expect(Validation.isValidEmail('user@'), isFalse);
      expect(Validation.isValidEmail('@example.com'), isFalse);
      expect(Validation.isValidEmail(''), isFalse);
    });

    test('passwords under 8 characters are rejected', () {
      expect(Validation.passwordProblem('short'), isNotNull);
      expect(Validation.passwordProblem('1234567'), isNotNull);
      expect(Validation.passwordProblem('12345678'), isNull);
    });

    test('password confirmation must match exactly', () {
      expect(
        Validation.passwordsMatch('same-password', 'same-password'),
        isTrue,
      );
      expect(Validation.passwordsMatch('one', 'two'), isFalse);
    });

    test('barcode normalization trims but never drops characters', () {
      // v1's dead lookup dropped the first character of every
      // barcode; normalization must never do that.
      expect(Barcode.normalized('  012345678905  '), '012345678905');
      expect(Barcode.normalized('012345678905'), '012345678905');
      expect(Barcode.isUsable('012345678905'), isTrue);
      expect(Barcode.isUsable('   '), isFalse);
      expect(Barcode.isUsable(''), isFalse);
    });
  });
}
