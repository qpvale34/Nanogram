import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';

void main() {
  test('3D sculpture integrity and bottom-up support', () {
    for (final NonogramPuzzle p in kBuiltInPuzzles) {
      expect(p.height, 5);
      expect(p.size, 5);
      expect(p.depth, 1);
      expect(p.totalTargetCells, greaterThan(0));
      for (int y = 0; y < p.height; y++) {
        expect(p.rowCluesForLayer(y).length, 1);
        expect(p.colCluesForLayer(y).length, 5);
        expect(p.requiredOreCountsForLayer(y).isNotEmpty, isTrue);
        for (int r = 0; r < p.depth; r++) {
          for (int c = 0; c < p.size; c++) {
            if (p.layers[y][r][c] != null && y > 0) {
              expect(
                p.layers[y - 1][r][c],
                isNotNull,
                reason: '${p.id} has floating block at ($y,$r,$c)',
              );
            }
          }
        }
      }
    }
  });

  testWidgets(
    'Side layer rail switches layers and confirm collapses workbench to 3D stage',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 600));
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.textContaining('Çalışma Masası'), findsOneWidget);
      expect(find.textContaining('Kat 1/5'), findsOneWidget);
      expect(find.text('Yakut Kalp'), findsOneWidget);
      expect(find.text('Altın Taç'), findsOneWidget);
      expect(find.text('Zümrüt Kule'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('layer_btn_1')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Kat 2/5'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('layer_btn_0')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Kat 1/5'), findsOneWidget);

      for (int i = 0; i < 5; i++) {
        await tester.tap(find.byTooltip('İpucu'));
        await tester.pump(const Duration(milliseconds: 60));
      }

      await tester.tap(find.byKey(const ValueKey<String>('confirm_layer_btn')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Kat 1 Onaylandı!'), findsOneWidget);
      expect(find.text('Sonraki Kat'), findsOneWidget);

      await tester.tap(find.text('Sonraki Kat'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.textContaining('Kat 2/5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Wrong placement triggers 3D TNT explosion with coordinates and returns to fix',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 600));
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump(const Duration(milliseconds: 250));

      final VoxelCanvas3DState canvasState = tester.state<VoxelCanvas3DState>(
        find.byType(VoxelCanvas3D),
      );
      expect(canvasState.getPlatformCellScreenCenter(0, 1), isNotNull);

      await tester.tap(find.text('Zümrüt').last);
      await tester.pump(const Duration(milliseconds: 80));

      await tester.tap(find.byKey(const ValueKey<String>('wb_cell_0_1')));
      await tester.pump(const Duration(milliseconds: 80));

      await tester.tap(find.byKey(const ValueKey<String>('confirm_layer_btn')));
      await tester.pump(const Duration(milliseconds: 1100));

      expect(find.text('PATLADI!'), findsOneWidget);
      expect(find.textContaining('Kat 1, Satır 1, Sütun 1'), findsOneWidget);

      await tester.tap(find.text('Masaya Dön ve Düzelt'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('PATLADI!'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '360x760 zero overflow, puzzle switching, and quick solve opens Sculta 3D showcase',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 760));
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('3. şahıs'), findsNothing);
      expect(find.text('1. şahıs'), findsNothing);
      expect(find.text('Otomatik Döndür'), findsNothing);
      expect(find.text('Tel Kafes'), findsNothing);

      await tester.tap(find.text('Altın Taç'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Kat 1/5'), findsOneWidget);

      await tester.tap(find.byTooltip('Hızlı çöz'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('1/3 Kupa'), findsOneWidget);
      expect(find.text('Altın Taç çözüldü!'), findsOneWidget);
      expect(find.text('3D Vitrinde Gör'), findsOneWidget);

      await tester.tap(find.text('3D Vitrinde Gör'));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Otomatik Döndür'), findsOneWidget);
      expect(find.text('Tel Kafes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
