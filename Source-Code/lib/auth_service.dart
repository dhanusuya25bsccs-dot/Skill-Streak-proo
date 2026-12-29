import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthResult {
  const AuthResult({required this.success, required this.message});
  final bool success;
  final String message;
}

class AuthService {
  AuthService(this.preferences);
  final SharedPreferences preferences;

  String _hash(String value) => sha256.convert(utf8.encode(value)).toString();
  String _normalizeEmail(String email) => email.trim().toLowerCase();

  Future<AuthResult> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    if (name.trim().isEmpty) {
      return const AuthResult(success: false, message: 'Enter your full name.');
    }
    if (preferences.containsKey('auth_email') &&
        preferences.getString('auth_email') == normalizedEmail) {
      return const AuthResult(success: false, message: 'An account with this email already exists.');
    }
    await preferences.setString('auth_name', name.trim());
    await preferences.setString('auth_email', normalizedEmail);
    await preferences.setString('auth_password_hash', _hash(password));
    await preferences.setString('profile_name', name.trim());
    await preferences.setString('profile_email', normalizedEmail);
    await preferences.setBool('signedIn', true);
    return const AuthResult(success: true, message: 'Account created successfully.');
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final registeredEmail = preferences.getString('auth_email');
    final registeredHash = preferences.getString('auth_password_hash');
    if (registeredEmail == null || registeredHash == null) {
      return const AuthResult(success: false, message: 'No account found. Create an account first.');
    }
    if (registeredEmail != normalizedEmail) {
      return const AuthResult(success: false, message: 'No account found for this email.');
    }
    if (registeredHash != _hash(password)) {
      return const AuthResult(success: false, message: 'Incorrect password.');
    }
    await preferences.setBool('signedIn', true);
    await preferences.setString('profile_name', preferences.getString('auth_name') ?? 'Creative Learner');
    await preferences.setString('profile_email', normalizedEmail);
    return const AuthResult(success: true, message: 'Logged in successfully.');
  }

  Future<AuthResult> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    if (preferences.getString('auth_email') != normalizedEmail) {
      return const AuthResult(success: false, message: 'No account found for this email.');
    }
    await preferences.setString('auth_password_hash', _hash(newPassword));
    return const AuthResult(success: true, message: 'Password reset successfully.');
  }

  Future<void> logout() => preferences.setBool('signedIn', false);
}
