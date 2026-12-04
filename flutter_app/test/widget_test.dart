import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pattubook/main.dart';

void main() {
  testWidgets('PattuBookApp renders Customers and Vendors dashboard',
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

    await tester.scrollUntilVisible(
      find.text('Ramesh Kumar'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Ramesh Kumar'), findsOneWidget);

    await tester.tap(find.textContaining('Vendors ('));
    await tester.pumpAndSettle();
    expect(find.text('Annapurna Wholesale'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
