import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';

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

  testWidgets(
    'SideLayerRail + 1x5 ElectronicsWorkbench placement confirms tier to 3D stage',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 600));
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('OWON'), findsOneWidget);
      expect(find.text('KAT 1/5'), findsOneWidget);
      expect(find.text('Yakut Kalp'), findsOneWidget);
      expect(find.text('Altın Taç'), findsOneWidget);
      expect(find.text('Zümrüt Elmas'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('layer_btn_1')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('KAT 2/5'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('layer_btn_0')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('KAT 1/5'), findsOneWidget);

      // Manually place Kat 1 of Yakut Kalp: [null, null, ruby, null, null]
      await tester.tap(find.byKey(const ValueKey<String>('ore_tray_ruby')));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byKey(const ValueKey<String>('wb_slot_2')));
      await tester.pump(const Duration(milliseconds: 60));

      await tester.tap(find.byKey(const ValueKey<String>('confirm_layer_btn')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Kat 1 Onaylandı!'), findsOneWidget);
      expect(find.text('Sonraki Kat'), findsOneWidget);

      await tester.tap(find.text('Sonraki Kat'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('KAT 2/5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Wrong slot placement triggers OVERLOAD + 3D TNT explosion and recovers',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 600));
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump(const Duration(milliseconds: 250));

      final VoxelCanvas3DState canvasState = tester.state<VoxelCanvas3DState>(
        find.byType(VoxelCanvas3D),
      );
      expect(canvasState.getPlatformSlotScreenCenter(2), isNotNull);

      await tester.tap(find.byKey(const ValueKey<String>('ore_tray_emerald')));
      await tester.pump(const Duration(milliseconds: 80));

      await tester.tap(find.byKey(const ValueKey<String>('wb_slot_2')));
      await tester.pump(const Duration(milliseconds: 80));

      await tester.tap(find.byKey(const ValueKey<String>('confirm_layer_btn')));
      await tester.pump(const Duration(milliseconds: 1100));

      expect(find.text('OVERLOAD'), findsOneWidget);
      expect(find.text('PATLADI!'), findsOneWidget);
      expect(find.textContaining('Kat 1, Sütun 3'), findsOneWidget);

      await tester.tap(find.text('Masaya Dön ve Düzelt'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('PATLADI!'), findsNothing);
      expect(find.text('OVERLOAD'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '360x760 zero overflow, puzzle switching, and quick solve opens 3D showcase',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 760));
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('OWON'), findsOneWidget);
      expect(find.text('KAT 1/5'), findsOneWidget);
      expect(find.text('3. şahıs'), findsNothing);
      expect(find.text('1. şahıs'), findsNothing);
      expect(find.text('Otomatik Döndür'), findsNothing);
      expect(find.text('Tel Kafes'), findsNothing);

      await tester.tap(find.text('Altın Taç'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('KAT 1/5'), findsOneWidget);

      await tester.tap(find.byTooltip('Hızlı çöz'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Stage 1 · 1/3 Kupa'), findsOneWidget);
      expect(find.text('Altın Taç çözüldü!'), findsOneWidget);
      expect(find.text('3D Vitrinde Gör'), findsOneWidget);

      await tester.tap(find.text('3D Vitrinde Gör'));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Otomatik Döndür'), findsOneWidget);
      expect(find.text('Tel Kafes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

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

  testWidgets(
    'Workbench sits in lower third of 360x760 with all 5 slots and confirm in view',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 760));
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump(const Duration(milliseconds: 250));

      final Rect screen = const Rect.fromLTWH(0, 0, 360, 760);
      final double lowerThirdTop = 760 * 2 / 3;

      for (int x = 0; x < 5; x++) {
        final Finder slot = find.byKey(ValueKey<String>('wb_slot_$x'));
        expect(slot, findsOneWidget);
        final Rect slotRect = tester.getRect(slot);
        expect(slotRect.top, greaterThanOrEqualTo(lowerThirdTop));
        expect(screen.contains(slotRect.topLeft), isTrue);
        expect(screen.contains(slotRect.bottomRight), isTrue);
      }

      final Finder confirm = find.byKey(
        const ValueKey<String>('confirm_layer_btn'),
      );
      expect(confirm, findsOneWidget);
      final Rect confirmRect = tester.getRect(confirm);
      expect(confirmRect.top, greaterThanOrEqualTo(lowerThirdTop));
      expect(screen.contains(confirmRect.topLeft), isTrue);
      expect(screen.contains(confirmRect.bottomRight), isTrue);
    },
  );
}
