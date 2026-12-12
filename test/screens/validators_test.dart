import 'package:flutter_test/flutter_test.dart';
import 'package:zakovat_club/screens/auth/validators.dart';

void main() {
  group('studentId', () {
    test('accepts 6 digits', () {
      expect(Validators.studentId('240412'), isNull);
      expect(Validators.studentId(' 240412 '), isNull);
    });

    test('rejects empty, short, long and letters', () {
      expect(Validators.studentId(''), isNotNull);
      expect(Validators.studentId(null), isNotNull);
      expect(Validators.studentId('24041'), isNotNull);
      expect(Validators.studentId('2404123'), isNotNull);
      expect(Validators.studentId('24o412'), isNotNull);
    });
  });

  group('password', () {
    test('needs at least 6 characters', () {
      expect(Validators.password('123456'), isNull);
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password(''), isNotNull);
    });
  });

  group('name', () {
    test('required and not too short', () {
      expect(Validators.name('Muzaffarbek Sharipov'), isNull);
      expect(Validators.name('  '), isNotNull);
      expect(Validators.name('Al'), isNotNull);
    });
  });

  group('faculty', () {
    test('must be chosen', () {
      expect(Validators.faculty('Computer Science'), isNull);
      expect(Validators.faculty(null), isNotNull);
      expect(Validators.faculty(''), isNotNull);
    });
  });

  group('phone', () {
    test('accepts +998 with 9 digits, spaces and dashes allowed', () {
      expect(Validators.phone('+998901234567'), isNull);
      expect(Validators.phone('+998 90 123 45 67'), isNull);
      expect(Validators.phone('+998 90 123-45-67'), isNull);
    });

    test('rejects other formats', () {
      expect(Validators.phone(''), isNotNull);
      expect(Validators.phone('901234567'), isNotNull);
      expect(Validators.phone('+99890123456'), isNotNull);
      expect(Validators.phone('+7 900 123 45 67'), isNotNull);
      expect(Validators.phone('+998 90 123 45 6a'), isNotNull);
    });
  });

  group('telegram', () {
    test('accepts @username', () {
      expect(Validators.telegram('@aziza_k'), isNull);
      expect(Validators.telegram('@shoxrux'), isNull);
    });

    test('rejects missing @, too short, bad characters', () {
      expect(Validators.telegram(''), isNotNull);
      expect(Validators.telegram('aziza_k'), isNotNull);
      expect(Validators.telegram('@abc'), isNotNull);
      expect(Validators.telegram('@1abcde'), isNotNull);
      expect(Validators.telegram('@aziza-k'), isNotNull);
      expect(Validators.telegram('@${'a' * 33}'), isNotNull);
    });
  });

  group('teamName', () {
    test('3 to 30 characters', () {
      expect(Validators.teamName('Owls'), isNull);
      expect(Validators.teamName('ab'), isNotNull);
      expect(Validators.teamName('a' * 31), isNotNull);
      expect(Validators.teamName('   '), isNotNull);
    });
  });
}
