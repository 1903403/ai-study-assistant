/// Form validation rules for the auth screens.
///
/// Each function returns an error message, or `null` when the value is
/// valid; exactly the shape `TextFormField.validator` expects. Keeping them
/// as plain functions (no widgets) makes them trivial to unit test; see
/// `test/features/auth/validators_test.dart`.
abstract final class Validators {
  /// Minimum password length. Supabase's default minimum is 6; we ask for 8
  /// because student accounts hold personal study data.
  static const minPasswordLength = 8;

  // A pragmatic email check: something@something.tld, no spaces.
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your email address';
    if (!_email.hasMatch(v)) return 'That email doesn\'t look right';
    return null;
  }

  /// For sign-in we only check it's not empty: the server decides if it's
  /// correct, and we don't want to hint at the rules for existing accounts.
  static String? signInPassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password';
    return null;
  }

  /// For new passwords (sign-up, reset): length + at least one letter and
  /// one number.
  static String? newPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Choose a password';
    if (v.length < minPasswordLength) {
      return 'Use at least $minPasswordLength characters';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'Include at least one letter and one number';
    }
    return null;
  }

  /// Checks the confirmation matches [password].
  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Confirm your password';
    if (value != password) return 'Passwords don\'t match';
    return null;
  }

  /// First/last name: required, letters plus spaces, hyphens and apostrophes
  /// (e.g. "Ade-Ola", "O'Neil", "Mary Jane").
  static String? name(String? value, {String field = 'name'}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your $field';
    if (v.length > 50) return 'That $field is too long';
    if (!RegExp(r"^[\p{L}][\p{L} '\-]*$", unicode: true).hasMatch(v)) {
      return 'Use letters only';
    }
    return null;
  }

  /// Rough password strength from 0 (empty) to 4 (strong), shown as a meter
  /// on the sign-up screen. Purely a hint; [newPassword] is the real rule.
  static int passwordStrength(String value) {
    if (value.isEmpty) return 0;
    var score = 0;
    if (value.length >= minPasswordLength) score++;
    if (value.length >= 12) score++;
    if (RegExp(r'[a-z]').hasMatch(value) && RegExp(r'[A-Z]').hasMatch(value)) {
      score++;
    }
    if (RegExp(r'\d').hasMatch(value)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(value)) score++;
    return score.clamp(1, 4);
  }
}
