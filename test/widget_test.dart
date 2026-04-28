// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:ebook/main.dart';

void main() {
  testWidgets('shows ebook library screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Pocket Library'), findsOneWidget);
    expect(find.text('Search by title, author, or genre'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Mystery'), findsAtLeastNWidgets(1));
    expect(find.text('The Adventures of Sherlock Holmes'), findsOneWidget);
    expect(find.text('Downloaded only'), findsOneWidget);
  });
}
