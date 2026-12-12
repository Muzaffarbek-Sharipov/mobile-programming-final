// Form validators. Each returns an error message, or null when the value is ok.
abstract final class Validators {
  static final _studentId = RegExp(r'^\d{6}$');
  static final _phone = RegExp(r'^\+998\d{9}$');
  static final _telegram = RegExp(r'^@[A-Za-z][A-Za-z0-9_]{4,31}$');

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your full name';
    if (v.length < 3) return 'Name is too short';
    return null;
  }

  static String? studentId(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your student ID';
    if (!_studentId.hasMatch(v)) return 'Student ID is 6 digits';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter a password';
    if (v.length < 6) return 'At least 6 characters';
    return null;
  }

  static String? faculty(String? value) =>
      (value == null || value.isEmpty) ? 'Choose your faculty' : null;

  // Spaces and dashes are fine: +998 90 123-45-67
  static String? phone(String? value) {
    final v = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (v.isEmpty) return 'Enter your phone number';
    if (!_phone.hasMatch(v)) return 'Use the format +998 XX XXX XX XX';
    return null;
  }

  static String? telegram(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter your Telegram username';
    if (!v.startsWith('@')) return 'Username starts with @';
    if (!_telegram.hasMatch(v)) {
      return '5–32 letters, digits or _, starting with a letter';
    }
    return null;
  }

  static String? teamName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter a team name';
    if (v.length < 3 || v.length > 30) return 'Team name is 3–30 characters';
    return null;
  }
}
