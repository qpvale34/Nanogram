import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/confetti_overlay.dart';

void main() {
  test('5x5x1 sculpture integrity, UTF-8 metadata, and clues', () {
    expect(kBuiltInPuzzles.length, 3);
    for (final NonogramPuzzle p in kBuiltInPuzzles) {
      expect(p.height, 5);
      expect(p.size, 5);
      expect(p.depth, 1);
      expect(p.subtitle, contains('5×5×1'));
      expect(p.subtitle.contains('\uFFFD'), isFalse);
      expect(p.subtitle.contains('?'), isFalse);
      expect(p.totalTargetCells, greaterThan(0));
      expect(p.colClues.length, 5);

      for (int y = 0; y < p.height; y++) {
        expect(p.rowCluesForLayer(y).length, 1);
        expect(p.colCluesForLayer(y).length, 5);
        expect(p.requiredOreCountsForLayer(y).isNotEmpty, isTrue);
      }
    }
  });

  test('Stage 1 occupied cells and ores match every original GLB face', () {
    const ores = {
      'ruby_gloss': OreType.ruby,
      'ruby_gem': OreType.ruby,
      'crown_gold': OreType.gold,
      'sapphire_gem': OreType.sapphire,
      'emerald_gloss': OreType.emerald,
    };
    for (final puzzle in kBuiltInPuzzles) {
      final mesh = GlbLoader.parse(File(puzzle.glbAssetPath).readAsBytesSync());
      final slots = List<OreType?>.filled(puzzle.size * puzzle.height, null);
      for (final face in mesh.triangles) {
        final cell = mesh.stageCellForTriangle(face);
        if (cell < 0) continue;
        final ore = ores[mesh.materials[face.materialIndex].name];
        expect(ore, isNotNull);
        expect(puzzle.layers[cell ~/ puzzle.size][0][cell % puzzle.size], ore);
        slots[cell] = ore;
      }
      expect(
        slots,
        puzzle.layers.expand((layer) => layer.single).toList(),
        reason: puzzle.title,
      );
    }
  });

  Future<void> start(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const Nanogram3DApp());
    await tester.pump();
  }

  Future<void> tapCell(WidgetTester tester, int col) async {
    final canvas = find.byType(VoxelCanvas3D);
    final point = tester
        .state<VoxelCanvas3DState>(canvas)
        .getPlatformSlotScreenCenter(col)!;
    await tester.tapAt(tester.getTopLeft(canvas) + point);
    await tester.pump();
  }

  testWidgets(
    'Long press previews the selected trophy and preserves progress',
    (tester) async {
      await start(tester);
      expect(find.text('Nanogram 3D'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Onayla'), findsNothing);
      expect(find.byKey(const ValueKey('wb_slot_0')), findsNothing);
      final bench = find.byKey(const ValueKey('workbench'));
      expect(tester.getRect(bench).top, greaterThan(760 * 2 / 3));
      await tapCell(tester, 2);
      for (final puzzle in kBuiltInPuzzles.take(2)) {
        if (puzzle.id != 'heart') {
          await tester.tap(find.byKey(const ValueKey('puzzle_picker')));
          await tester.pumpAndSettle();
          await tester.tap(find.text(puzzle.title).last);
          await tester.pumpAndSettle();
        }
        await tester.longPress(find.byKey(const ValueKey('ore_tray_gold')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final viewer = tester.widget<Glb3DViewer>(find.byType(Glb3DViewer));
        expect(viewer.assetPath, puzzle.glbAssetPath);
        expect(viewer.autoRotate, isTrue);
        await tester.tap(find.byTooltip('Kapat'));
        await tester.pumpAndSettle();
        expect(find.byType(Glb3DViewer), findsNothing);
        final stage = tester.widget<VoxelCanvas3D>(find.byType(VoxelCanvas3D));
        expect(stage.selectedLayer, puzzle.id == 'heart' ? 1 : 0);
      }
    },
  );

  testWidgets(
    'Wrong ore explodes immediately and offers retry after one second',
    (tester) async {
      await start(tester);
      await tester.tap(find.byKey(const ValueKey('ore_tray_emerald')));
      await tester.pump();
      await tapCell(tester, 2);
      expect(
        tester.widget<VoxelCanvas3D>(find.byType(VoxelCanvas3D)).explosion?.col,
        2,
      );
      await tester.pump(const Duration(milliseconds: 999));
      expect(find.text('PATLADI!'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.textContaining('Kat 1, Sütun 3'), findsOneWidget);
      await tester.tap(find.text('Tekrar Dene'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('ore_tray_ruby')));
      await tester.pump();
      await tapCell(tester, 2);
      expect(find.text('Kat 2/5'), findsOneWidget);
    },
  );

  testWidgets('Bench tools, inline win, next and replay', (tester) async {
    await start(tester);
    await tester.tap(find.text('Masayı Gizle'));
    await tester.pump();
    expect(find.byKey(const ValueKey('ore_tray_ruby')), findsNothing);
    await tester.tap(find.text('Masayı Aç'));
    await tester.pump();
    final canvas = tester.state<VoxelCanvas3DState>(find.byType(VoxelCanvas3D));
    final before = canvas.getPlatformSlotScreenCenter(1);
    await tester.pump(const Duration(seconds: 1));
    expect(canvas.getPlatformSlotScreenCenter(1), before);
    await tester.tap(find.byTooltip('Platformu 45° döndür'));
    await tester.pump();
    expect(canvas.getPlatformSlotScreenCenter(1), isNot(before));
    for (int i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('bench_tools')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hızlı çöz'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(ConfettiOverlay), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      if (i < 2) {
        await tester.tap(find.text('Sonraki Model'));
        await tester.pumpAndSettle();
      }
    }
    expect(find.text('Stage 1 Tamamlandı!'), findsOneWidget);
    await tester.tap(find.text('Tekrar Oyna'));
    await tester.pump();
    expect(find.text('Kat 1/5'), findsOneWidget);
    expect(find.byType(ConfettiOverlay), findsNothing);
  });
}
