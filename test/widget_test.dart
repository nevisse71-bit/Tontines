// This is a basic Flutter widget test.

import 'package:flutter_test/flutter_test.dart';
import 'package:tontines/main.dart';

void main() {
  testWidgets('App starts correctly', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const TontinesApp());

    // Verify that our app shows the title
    expect(find.text('Tontines'), findsOneWidget);
  });
}
