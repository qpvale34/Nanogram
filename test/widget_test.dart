import 'package:reklam_getirisi_uygulamasi/edition.dart';
import 'package:reklam_getirisi_uygulamasi/services/sample_ads.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/gold_cup.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/score_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/confetti_overlay.dart';

void main() {
  test(
    '11 Nanogram stages with three single-depth models and valid clues each',
    () {
      expect(kBuiltInPuzzles.length, 33);
      expect(kBuiltInPuzzles.map((p) => p.id).toSet(), hasLength(33));
      for (final (index, puzzle) in kBuiltInPuzzles.indexed) {
        expect(puzzle.stage, index ~/ 3 + 1);
        expect(puzzle.level, index % 3 + 1);
      }
      for (final NonogramPuzzle p in kBuiltInPuzzles) {
        expect(p.height, p.size);
        expect(p.size, isIn([5, 7, 9, 11, 13, 15, 17, 19]));
        expect(p.depth, 1);
        expect(p.subtitle, contains('${p.size}×${p.height}×1'));
        expect(p.subtitle.contains('\uFFFD'), isFalse);
        expect(p.subtitle.contains('?'), isFalse);
        expect(p.totalTargetCells, greaterThan(0));
        expect(p.colClues.length, p.size);

        for (int y = 0; y < p.height; y++) {
          expect(p.rowCluesForLayer(y).length, 1);
          expect(p.colCluesForLayer(y).length, p.size);
          expect(p.requiredOreCountsForLayer(y).isNotEmpty, isTrue);
        }
      }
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
    for (final puzzle in kBuiltInPuzzles.take(3)) {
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

  if (isHexApp) return;
  Future<void> start(WidgetTester tester, {bool replay = false}) async {
    SharedPreferences.setMockInitialValues({
      if (replay) 'completed_trophies:ADA': ['heart'],
    });
    await tester.binding.setSurfaceSize(const Size(360, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      Nanogram3DApp(watchAd: () async => RewardResult.earned),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('menu_new_game_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mode_new_game')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('player_name')), 'ADA');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('player_submit')));
    await tester.pumpAndSettle();
    await tester.pump();
    expect(find.byKey(const ValueKey('game_shop')), findsOneWidget);
  }

  Future<void> tapCell(WidgetTester tester, int row, int col) async {
    final canvas = find.byType(VoxelCanvas3D);
    final point = tester
        .state<VoxelCanvas3DState>(canvas)
        .getPlatformCellScreenCenter(row, col)!;
    await tester.tapAt(tester.getTopLeft(canvas) + point);
    await tester.pump();
  }

  testWidgets(
    'Long press previews the selected trophy and preserves progress',
    (tester) async {
      await start(tester, replay: true);
      expect(find.text('Nanogram 3D · ADA'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Onayla'), findsNothing);
      expect(find.byKey(const ValueKey('wb_slot_0')), findsNothing);
      final bench = find.byKey(const ValueKey('workbench'));
      expect(tester.getRect(bench).top, greaterThan(760 * 2 / 3));
      await tester.tap(find.byKey(const ValueKey('ore_tray_ruby')));
      await tester.pump();
      await tapCell(tester, 0, 2);
      await tester.pump(const Duration(milliseconds: 350));
      for (final puzzle in kBuiltInPuzzles.take(2)) {
        if (puzzle.id != 'heart') {
          await tester.tap(find.byKey(const ValueKey('next_puzzle')));
          await tester.pumpAndSettle();
        }
        final gesture = await tester.startGesture(
          tester.getCenter(find.byKey(const ValueKey('trophy_preview_hold'))),
        );
        await tester.pump(const Duration(milliseconds: 300));
        final viewer = tester.widget<Glb3DViewer>(find.byType(Glb3DViewer));
        expect(viewer.assetPath, puzzle.glbAssetPath);
        expect(viewer.frontPreview, isTrue);
        final state = tester.state<Glb3DViewerState>(find.byType(Glb3DViewer));
        expect(state.orientation, (0.0, .22));
        expect(state.zoom, Glb3DViewer.maxZoom);
        expect(viewer.initialZoom, Glb3DViewer.maxZoom);
        expect(viewer.autoRotate, isTrue);
        expect(
          find.descendant(
            of: find.byType(VoxelCanvas3D),
            matching: find.byType(CustomPaint),
          ),
          findsWidgets,
        );
        final second = await tester.startGesture(const Offset(180, 300));
        await tester.pump();
        await second.moveBy(const Offset(45, 20));
        await tester.pump();
        await second.up();
        await tester.pump();
        expect(find.byType(Glb3DViewer), findsOneWidget);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.byType(Glb3DViewer), findsNothing);
      }
      await tester.tap(find.byKey(const ValueKey('bench_tools')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aşamalar ve kayıtlar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nano_model_heart')));
      await tester.pumpAndSettle();
      final restored = tester.widget<VoxelCanvas3D>(find.byType(VoxelCanvas3D));
      expect(restored.placed[0][2], OreType.ruby);
      await tester.tap(find.byKey(const ValueKey('bench_tools')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sıfırdan başla'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Sıfırdan başla'));
      await tester.pumpAndSettle();
      final reset = tester.widget<VoxelCanvas3D>(find.byType(VoxelCanvas3D));
      expect(reset.placed[0][2], isNull);
    },
  );

  testWidgets(
    'Wrong ore animates, explodes, then offers retry after one second',
    (tester) async {
      await start(tester);
      await tester.tap(find.byKey(const ValueKey('ore_tray_ruby')));
      await tester.pump();
      const channel = MethodChannel('com.nanogram3d.app/game_audio');
      final cues = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'play') cues.add(call.arguments['cue'] as String);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      const targetRow = 0, targetCol = 2;
      VoxelCanvas3D board() => tester.widget(find.byType(VoxelCanvas3D));
      await tapCell(tester, 4, 1);
      await tester.pump(const Duration(milliseconds: 356));
      expect(board().placed[4][1], OreType.ruby);
      await tester.tap(find.byKey(const ValueKey('ore_tray_emerald')));
      await tester.pump();
      await tapCell(tester, targetRow, targetCol);
      await tester.pump(const Duration(milliseconds: 339));
      expect(board().explosion, isNull);
      expect(board().pendingOre, OreType.emerald);
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        tester.widget<VoxelCanvas3D>(find.byType(VoxelCanvas3D)).explosion?.col,
        targetCol,
      );
      await tester.pump(const Duration(milliseconds: 999));
      expect(find.text('PATLADI!'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.textContaining('Seçilen:'), findsOneWidget);
      expect(cues, [
        'placement_suspense',
        'snap',
        'ore_select',
        'placement_suspense',
        'fail_explosion',
      ]);
      await tester.tap(find.text('Tekrar Dene'));
      await tester.pump();
      expect(board().placed[4][1], OreType.ruby);
      expect(board().placed[targetRow][targetCol], isNull);
      await tester.tap(find.byKey(const ValueKey('ore_tray_ruby')));
      await tester.pump();
      await tapCell(tester, 0, 2);
      await tester.pump(const Duration(milliseconds: 350));
    },
  );

  testWidgets('Bench tools, inline win, next and replay', (tester) async {
    await start(tester);
    final canvas = tester.state<VoxelCanvas3DState>(find.byType(VoxelCanvas3D));
    final before = canvas.getPlatformCellScreenCenter(0, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(canvas.getPlatformCellScreenCenter(0, 1), before);
    await tester.tap(find.byKey(const ValueKey('rotation_toggle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(canvas.getPlatformCellScreenCenter(0, 1), isNot(before));
    await tester.tap(find.byKey(const ValueKey('rotation_toggle')));
    await tester.pump();
    final stopped = canvas.getPlatformCellScreenCenter(0, 1);
    await tester.pump(const Duration(milliseconds: 200));
    expect(canvas.getPlatformCellScreenCenter(0, 1), stopped);
    for (int i = 0; i < kBuiltInPuzzles.length; i++) {
      await tester.tap(find.byKey(const ValueKey('bench_tools')));
      await tester.pumpAndSettle();
      if (i == 0) {
        expect(find.text('Aşamalar ve kayıtlar'), findsOneWidget);
        expect(find.text('Sıfırdan başla'), findsOneWidget);
        expect(find.text('Hızlı Çöz'), findsOneWidget);
        expect(find.text('İpucu'), findsNothing);
        expect(find.text('Kamerayı sıfırla'), findsNothing);
      }
      await tester.tap(find.text('Hızlı Çöz'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(ConfettiOverlay), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      if (i < kBuiltInPuzzles.length - 1) {
        await tester.tap(find.text('Sonraki Model'));
        await tester.pumpAndSettle();
        if (i >= 2) {
          expect(find.byKey(const ValueKey('support_dialog')), findsOneWidget);
          await tester.tap(
            find.byKey(ValueKey(i == 3 ? 'support_watch' : 'support_skip')),
          );
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('premium_done')), findsNothing);
        }
        final popup = find.byKey(const ValueKey('new_blocks_popup'));
        if (i == 8) {
          expect(popup, findsOneWidget);
          expect(
            find.descendant(of: popup, matching: find.text('Ametist')),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const ValueKey('new_blocks_done')));
          await tester.pumpAndSettle();
        } else {
          expect(popup, findsNothing);
        }
      }
    }
    expect(find.byType(GoldCup), findsNothing);
    expect(find.text('Nanogram 3D · Altın Kupa'), findsNothing);
    expect(find.byKey(const ValueKey('share_cup')), findsNothing);
    expect(find.byKey(const ValueKey('lift_cup')), findsOneWidget);
    expect(find.text('Kupayı Kaldır'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lift_cup')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Nanogram 3D · Altın Kupa'), findsOneWidget);
    expect(find.byType(GoldCup), findsOneWidget);
    expect(find.textContaining('Aşamalar yeniden kilitlendi'), findsOneWidget);
    expect(find.byKey(const ValueKey('share_cup')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('share_cup')));
    await tester.pump();
    for (int frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final preview = tester.widget<ScorePreview>(find.byType(ScorePreview));
    expect(preview.player, 'ADA');
    expect(preview.hex, isFalse);
    expect(preview.isCup, isTrue);
    expect(preview.score, 0); // Quick solve awards no points.
    await tester.binding.handlePopRoute();
    await tester.pump();
    for (int frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(ScorePreview), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('completed_trophies:ADA'), isEmpty);
    expect(prefs.getBool('nano_cup:ADA'), isTrue);
    expect(prefs.getInt('nano_cup:ADA:score'), preview.score);
    await tester.tap(find.byKey(const ValueKey('home_menu_button')));
    // The menu model keeps turning until another screen opens.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(GoldCup, skipOffstage: false), findsNothing);
    expect(find.byType(Glb3DViewer), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('menu_new_game_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mode_continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('saved_player_ADA')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Stage 1 · 1/3'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('next_puzzle')))
          .onPressed,
      isNull,
    );
    expect(find.byType(ConfettiOverlay), findsNothing);
  });
  testWidgets(
    'Share a manually completed heart with time, nickname and score',
    (tester) async {
      await start(tester);
      await tester.tap(find.byKey(const ValueKey('ore_tray_ruby')));
      await tester.pump();
      final heart = kBuiltInPuzzles.first;
      for (var row = 0; row < heart.height; row++) {
        for (var col = 0; col < heart.size; col++) {
          if (heart.layers[row][0][col] == null) continue;
          tester
              .widget<VoxelCanvas3D>(find.byType(VoxelCanvas3D))
              .onPlatformCellTap(row, col);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
        }
      }
      await tester.tap(find.byKey(const ValueKey('share_model')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final card = tester.widget<ScorePreview>(find.byType(ScorePreview));
      expect(card.hex, isFalse);
      expect(card.player, 'ADA');
      expect(card.modelId, heart.id);
      expect(card.title, heart.title);
      expect(card.score, greaterThan(0));
      expect(card.seconds, greaterThan(0));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
