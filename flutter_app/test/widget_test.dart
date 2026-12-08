import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pattubook/main.dart';
import 'package:pattubook/screens/home_screen.dart';
import 'package:pattubook/screens/language_picker_screen.dart';

void main() {
  testWidgets(
      'PattuBookApp opens AuthScreen with logo, Password & 4-Digit PIN',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: PattuBookApp()));

    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Email + Password').evaluate().isNotEmpty) break;
    }
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsWidgets);
    expect(find.text('Email + Password'), findsOneWidget);
    expect(find.text('Email + 4-Digit PIN'), findsOneWidget);

    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Merchant Name *'), findsOneWidget);
    expect(find.text('Shop Name *'), findsOneWidget);
    expect(find.text('Phone Number *'), findsOneWidget);
    expect(find.text('4-Digit Quick Login PIN *'), findsOneWidget);
    expect(find.text('Random'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LanguagePickerScreen shows 4 languages and updates live',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LanguagePickerScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('English'), findsOneWidget);
    expect(find.text('മലയാളം'), findsOneWidget);
    expect(find.text('தமிழ்'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);

    await tester.tap(find.text('മലയാളം'));
    await tester.pumpAndSettle();
    expect(find.text('തുടരുക'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'HomeScreen renders clean dashboard and switches language from top-right icon',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: HomeScreen()),
      ),
    );

    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('PattuBook').evaluate().isNotEmpty) break;
    }
    await tester.pumpAndSettle();

    expect(find.text('PattuBook'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('RECEIVABLE (CUSTOMERS)'), findsOneWidget);
    expect(find.text('PAYABLE (VENDORS)'), findsOneWidget);
    expect(find.text('Customers (0)'), findsOneWidget);
    expect(find.text('Vendors (0)'), findsOneWidget);

    // Switch language via top-right quick switcher to Malayalam
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('മലയാളം (Malayalam)'));
    await tester.pumpAndSettle();

    expect(find.text('മല'), findsOneWidget);
    expect(find.text('ഉപഭോക്താക്കൾ (0)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
