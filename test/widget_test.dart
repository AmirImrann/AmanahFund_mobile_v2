import 'package:amanahfund_mobile/main.dart';
import 'package:amanahfund_mobile/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Shows the login page when no session is saved', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Organization Login'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));

    await tester.ensureVisible(find.text('Log in'));
    await tester.tap(find.text('Log in'));
    await tester.pump();

    expect(find.text('Enter your email and password.'), findsOneWidget);
  });

  test('Formats money and dates like the website', () {
    expect(money('1234567.5'), 'RM 1,234,567.50');
    expect(money(null), 'RM 0.00');
    expect(formatDate('2026-12-22 10:00:00'), '22 Dec 2026');
    expect(formatDate(null), 'Date unavailable');
  });
}
