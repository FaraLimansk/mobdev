import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab2/main.dart';

void main() {
  testWidgets('contacts screen is rendered', (tester) async {
    await tester.pumpWidget(const ContactsApp());
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(SearchBar), findsOneWidget);
  });
}
