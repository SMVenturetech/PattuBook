import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pattubook/main.dart';

void main() {
  testWidgets('PattuBookApp renders Customers and Vendors dashboard',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: PattuBookApp()));
    await tester.pumpAndSettle();

    expect(find.text('PattuBook'), findsOneWidget);
    expect(find.text('RECEIVABLE (CUSTOMERS)'), findsOneWidget);
    expect(find.text('PAYABLE (VENDORS)'), findsOneWidget);
    expect(find.text('Ramesh Kumar'), findsOneWidget);
  });
}
