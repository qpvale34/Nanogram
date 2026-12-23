import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> enterNanodokuMap(WidgetTester tester) async {
  final enter = find.byKey(const ValueKey('nano_enter'));
  await tester.ensureVisible(enter);
  await tester.tap(enter);
  await tester.pumpAndSettle();

  final nameField = find.byKey(const ValueKey('nano_name'));
  if (nameField.evaluate().isNotEmpty) {
    await tester.ensureVisible(nameField);
    await tester.enterText(nameField, 'Deniz');
    final confirm = find.byKey(const ValueKey('nano_confirm_name'));
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
  }
}
