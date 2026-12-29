class FormValidation {
  static String? email(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || !trimmed.contains('@') || !trimmed.contains('.')) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String value) {
    if (value.length < 6) return 'Password must be at least 6 characters.';
    return null;
  }
}
