import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';

void main() {
  testWidgets(
    'Nanogram 3D renders puzzle, auto-solves, and opens 3D showcase',
    (WidgetTester tester) async {
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Nanogram 3D'), findsOneWidget);
      expect(find.text('Yakut Kalp'), findsWidgets);
      expect(find.text('Hızlı Çöz'), findsOneWidget);

      await tester.ensureVisible(find.text('Hızlı Çöz'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Hızlı Çöz'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Yakut Kalp Çözüldü!'), findsOneWidget);
      expect(find.text('3D Vitrinde Gör'), findsOneWidget);

      await tester.tap(find.text('3D Vitrinde Gör'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(Slider), findsOneWidget);
      expect(find.text('Otomatik Döndür'), findsOneWidget);
      expect(find.text('Tel Kafes'), findsOneWidget);
    },
  );
}
