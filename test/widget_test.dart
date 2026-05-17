import 'package:flutter_test/flutter_test.dart';

import 'package:medicine_reminder/main.dart';

void main() {
  testWidgets('App renders home screen', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MedicineReminderApp());

    // Verify that the home screen title is shown.
    expect(find.text('Medicine Reminder'), findsOneWidget);
  });
}
