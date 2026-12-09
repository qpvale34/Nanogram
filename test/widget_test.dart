import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reklam_getirisi_uygulamasi/main.dart';

void main() {
  testWidgets(
    '1st-person showcase platform, side layer rail, and 16-box workbench load',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 600));
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.text('Elmas').first);
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.textContaining('Çalışma Masası'), findsOneWidget);
      expect(find.textContaining('Kat 1/4'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('confirm_layer_btn')),
        findsOneWidget,
      );

      for (int r = 0; r < 4; r++) {
        for (int c = 0; c < 4; c++) {
          expect(
            find.byKey(ValueKey<String>('wb_cell_${r}_$c')),
            findsOneWidget,
          );
        }
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Side layer rail switches layers and confirm collapses workbench to 3D stage',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 600));
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.text('Elmas').first);
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byKey(const ValueKey<String>('layer_btn_1')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Kat 2/4'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('layer_btn_0')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Kat 1/4'), findsOneWidget);

      for (int i = 0; i < 16; i++) {
        await tester.tap(find.byTooltip('İpucu'));
        await tester.pump(const Duration(milliseconds: 80));
      }

      await tester.tap(find.byKey(const ValueKey<String>('confirm_layer_btn')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Kat 1 Onaylandı!'), findsOneWidget);
      expect(find.text('Sonraki Kat'), findsOneWidget);

      await tester.tap(find.text('Sonraki Kat'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.textContaining('Kat 2/4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Wrong workbench placement triggers 3D TNT explosion on confirm and returns to fix',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 600));
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.text('Elmas').first);
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.text('Zümrüt').last);
      await tester.pump(const Duration(milliseconds: 80));

      await tester.tap(find.byKey(const ValueKey<String>('wb_cell_0_1')));
      await tester.pump(const Duration(milliseconds: 80));

      await tester.tap(find.byKey(const ValueKey<String>('confirm_layer_btn')));
      await tester.pump(const Duration(milliseconds: 1100));

      expect(find.text('PATLADI!'), findsOneWidget);

      await tester.tap(find.text('Masaya Dön ve Düzelt'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('PATLADI!'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('No RenderFlex overflow at 360x760 and legacy controls removed', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 760));
    await tester.pumpWidget(const Nanogram3DApp());
    await tester.pump(const Duration(milliseconds: 250));

    await tester.tap(find.text('Elmas').first);
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Slime'), findsNothing);
    expect(find.text('Otomatik Döndür'), findsNothing);
    expect(find.text('Tel Kafes'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
