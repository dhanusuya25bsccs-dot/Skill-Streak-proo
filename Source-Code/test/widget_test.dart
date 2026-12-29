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
}
