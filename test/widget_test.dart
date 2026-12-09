import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';

void main() {
  test('3D sculpture integrity and bottom-up support', () {
    for (final NonogramPuzzle p in kBuiltInPuzzles) {
      expect(p.height, 4);
      expect(p.size, 4);
      expect(p.totalTargetCells, greaterThan(0));
      for (int y = 0; y < p.height; y++) {
        expect(p.rowCluesForLayer(y).length, 4);
        expect(p.colCluesForLayer(y).length, 4);
        expect(p.requiredOreCountsForLayer(y).isNotEmpty, isTrue);
        if (y > 0) {
          for (int r = 0; r < p.size; r++) {
            for (int c = 0; c < p.size; c++) {
              if (p.layers[y][r][c] != null) {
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
    }
  });

  testWidgets('Bottom-up layer progression and camera mode toggle', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const Nanogram3DApp());
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Kat 1/4'), findsOneWidget);
    expect(find.text('3. şahıs'), findsOneWidget);

    for (int i = 0; i < 12; i++) {
      await tester.tap(find.text('İpucu'));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Kat 2/4'), findsOneWidget);

    await tester.tap(find.byTooltip('Kamera Modu'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('1. şahıs'), findsOneWidget);
  });

  testWidgets('3D TNT explosion and retry', (WidgetTester tester) async {
    await tester.pumpWidget(const Nanogram3DApp());
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Zümrüt'));
    await tester.pump(const Duration(milliseconds: 80));

    final VoxelCanvas3DState canvasState = tester.state<VoxelCanvas3DState>(
      find.byType(VoxelCanvas3D),
    );
    final Offset? cellCenter = canvasState.getActiveCellScreenCenter(0, 1);
    expect(cellCenter, isNotNull);

    final Offset globalCenter =
        tester.getTopLeft(find.byType(VoxelCanvas3D)) + cellCenter!;
    await tester.tapAt(globalCenter);
    await tester.pump(const Duration(milliseconds: 1100));

    expect(find.text('PATLADI!'), findsOneWidget);
    expect(find.textContaining('Kat 1, Satır 1, Sütun 2'), findsOneWidget);
    expect(find.text('Tekrar Dene'), findsOneWidget);

    await tester.tap(find.text('Tekrar Dene'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Kat 1/4'), findsOneWidget);
    expect(find.textContaining('TEK HATA = BOMBA'), findsOneWidget);
  });

  testWidgets('Quick solve and Sculta 3D showcase transition', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const Nanogram3DApp());
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Hızlı Çöz'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Yakut Kalp Çözüldü!'), findsOneWidget);
    expect(find.text('3D Vitrinde Gör'), findsOneWidget);

    await tester.tap(find.text('3D Vitrinde Gör'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(Slider), findsOneWidget);
    expect(find.text('Otomatik Döndür'), findsOneWidget);
    expect(find.text('Tel Kafes'), findsOneWidget);
  });
}
