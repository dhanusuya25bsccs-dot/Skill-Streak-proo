// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:skillstreak/main.dart';
import 'package:skillstreak/validation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillstreak/auth_service.dart';

void main() {
  testWidgets('SkillStreak app builds', (WidgetTester tester) async {
    await tester.pumpWidget(const SkillStreakApp());
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  test('Form validation rejects invalid credentials', () {
    expect(FormValidation.email('invalid'), isNotNull);
    expect(FormValidation.email('learner@example.com'), isNull);
    expect(FormValidation.password('123'), isNotNull);
    expect(FormValidation.password('123456'), isNull);
  });

  test('AuthService signup and login work with email and password', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final auth = AuthService(preferences);

    final signup = await auth.signup(
      name: 'Dhanusuya',
      email: 'dhanusuya@example.com',
      password: 'Skill123',
    );
    expect(signup.success, isTrue);

    await auth.logout();
    final wrongLogin = await auth.login(
      email: 'dhanusuya@example.com',
      password: 'wrong123',
    );
    expect(wrongLogin.success, isFalse);

    final login = await auth.login(
      email: 'DHANUSUYA@EXAMPLE.COM',
      password: 'Skill123',
    );
    expect(login.success, isTrue);
  });

  testWidgets('Signup UI exposes name, email, and password fields', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = Store();
    await store.init();

    await tester.pumpWidget(MaterialApp(
      home: AuthScreen(store: store, onSignedIn: () {}),
    ));
    await tester.tap(find.text('New here? Create account'));
    await tester.pump();

    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('signup_name')), 'Dhanusuya');
    await tester.enterText(find.byKey(const Key('auth_email')), 'dhanusuya@example.com');
    await tester.enterText(find.byKey(const Key('auth_password')), 'Skill123');
    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(prefs.getString('auth_email'), 'dhanusuya@example.com');
  });

  testWidgets('Login UI validates and submits registered credentials', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final auth = AuthService(prefs);
    await auth.signup(
      name: 'Dhanusuya',
      email: 'dhanusuya@example.com',
      password: 'Skill123',
    );
    await auth.logout();

    final store = Store();
    await store.init();
    var loginSuccess = false;
    await tester.pumpWidget(MaterialApp(
      home: AuthScreen(store: store, onSignedIn: () => loginSuccess = true),
    ));

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('auth_email')), 'dhanusuya@example.com');
    await tester.enterText(find.byKey(const Key('auth_password')), 'Skill123');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(loginSuccess, isTrue);
  });
}
