import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pattubook/main.dart';

void main() {
  testWidgets(
      'PattuBookApp starts clean without dummy data and opens Login module',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: PattuBookApp()));

    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('PattuBook').evaluate().isNotEmpty) break;
    }
    await tester.pumpAndSettle();

    expect(find.text('PattuBook'), findsOneWidget);
    expect(find.text('RECEIVABLE (CUSTOMERS)'), findsOneWidget);
    expect(find.text('PAYABLE (VENDORS)'), findsOneWidget);
    expect(find.text('Customers (0)'), findsOneWidget);
    expect(find.text('Vendors (0)'), findsOneWidget);
    expect(find.text('No matching customers'), findsOneWidget);

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('PattuBook Account'), findsOneWidget);
    expect(find.text('Email + 4-Digit PIN'), findsOneWidget);

    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Shop Name *'), findsOneWidget);
    expect(find.text('4-Digit Quick Login PIN *'), findsOneWidget);
    expect(find.text('Random'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
