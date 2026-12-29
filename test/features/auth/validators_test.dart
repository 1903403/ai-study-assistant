import 'package:ai_study_assistant/features/auth/domain/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('email', () {
    test('accepts normal addresses, ignoring surrounding spaces', () {
      expect(Validators.email('ada@example.com'), isNull);
      expect(Validators.email('  ada.bello@uni.edu.ng '), isNull);
    });

    test('rejects empty and malformed addresses', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
      expect(Validators.email('ada'), isNotNull);
      expect(Validators.email('ada@example'), isNotNull);
      expect(Validators.email('ada @example.com'), isNotNull);
    });
  });

  group('newPassword', () {
    test('requires 8+ characters with a letter and a number', () {
      expect(Validators.newPassword('StudyHard1'), isNull);
      expect(Validators.newPassword('short1'), contains('8'));
      expect(Validators.newPassword('onlyletters'), contains('number'));
      expect(Validators.newPassword('12345678'), contains('letter'));
      expect(Validators.newPassword(''), isNotNull);
    });
  });

  test('signInPassword only checks it is not empty', () {
    expect(Validators.signInPassword('x'), isNull);
    expect(Validators.signInPassword(''), isNotNull);
  });

  test('confirmPassword must match', () {
    expect(Validators.confirmPassword('abc12345', 'abc12345'), isNull);
    expect(Validators.confirmPassword('abc12345', 'abc12346'), isNotNull);
    expect(Validators.confirmPassword('', 'abc12345'), isNotNull);
  });

  group('name', () {
    test('accepts real-world names', () {
      for (final n in ['Ada', 'Ade-Ola', "O'Neil", 'Mary Jane', 'Ọlámidé']) {
        expect(Validators.name(n), isNull, reason: n);
      }
    });

    test('rejects empty, numeric and over-long names', () {
      expect(Validators.name('  '), isNotNull);
      expect(Validators.name('Ada2'), isNotNull);
      expect(Validators.name('A' * 51), isNotNull);
    });
  });

  test('passwordStrength grows with length and variety', () {
    expect(Validators.passwordStrength(''), 0);
    expect(Validators.passwordStrength('abc'), 1);
    expect(
      Validators.passwordStrength('StudyHard2026!'),
      greaterThan(Validators.passwordStrength('studyhard')),
    );
    expect(Validators.passwordStrength('StudyHard2026!'), 4);
  });
}
