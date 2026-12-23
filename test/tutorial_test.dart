import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> pumpFrames(WidgetTester tester, [int count = 6]) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> runTutorialFlow(
    WidgetTester tester, {
    required bool hexMode,
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.runAsync(() async {
      if (hexMode) {
        await FreeMesh.load(blueprints.first);
        for (final cell in [(0, 2, 3), (1, 6, 3), (3, 2, 0)]) {
          final entry = blueprints.first.cells[cell]!;
          await FreeMesh.icon((entry.$1, entry.$2));
        }
      } else {
        await GlbLoader.fromAsset(kBuiltInPuzzles.first.glbAssetPath);
      }
    });

    await tester.pumpWidget(const Nanogram3DApp());
    await pumpFrames(tester, 10);

    final entryKey = hexMode ? 'free_mode_button' : 'menu_new_game_button';
    await tester.tap(find.byKey(ValueKey(entryKey)));
    await pumpFrames(tester, 8);

    await tester.ensureVisible(find.byKey(const ValueKey('mode_tutorial')));
    await tester.tap(find.byKey(const ValueKey('mode_tutorial')));
    await pumpFrames(tester, 10);

    final previewFinder = find.byKey(const ValueKey('tutorial_preview'));
    final previewGesture = await tester.startGesture(
      tester.getCenter(previewFinder),
    );
    await pumpFrames(tester, 6);
    await previewGesture.up();
    await pumpFrames(tester, 6);

    final canvasFinder = hexMode
        ? find.byType(FreeView)
        : find.byType(VoxelCanvas3D);
    expect(canvasFinder, findsOneWidget);
    final canvasGesture = await tester.startGesture(
      tester.getCenter(canvasFinder),
    );
    await canvasGesture.moveBy(const Offset(30, 0));
    await canvasGesture.moveBy(const Offset(50, 0));
    await pumpFrames(tester, 4);
    await canvasGesture.up();
    await pumpFrames(tester, 6);

    // Wrong tool index 2 before the first guided piece should not progress.
    await tester.tap(find.byKey(const ValueKey('lesson_tool_2')));
    await pumpFrames(tester, 4);
    await tester.tapAt(
      tester.getCenter(find.byKey(const ValueKey('lesson_target'))),
    );
    await pumpFrames(tester, 6);
    expect(find.byKey(const ValueKey('lesson_done')), findsNothing);

    final indices = hexMode ? const [0, 1, 2] : const [0, 0, 0];
    for (final index in indices) {
      await tester.tap(find.byKey(ValueKey('lesson_tool_$index')));
      await pumpFrames(tester, 4);
      await tester.tapAt(
        tester.getCenter(find.byKey(const ValueKey('lesson_target'))),
      );
      await pumpFrames(tester, 6);
    }

    final doneFinder = find.byKey(const ValueKey('lesson_done'));
    expect(doneFinder, findsNothing);
    final toggle = find.byKey(const ValueKey('swipe_fill_toggle'));
    expect(find.text('Kaydır-Doldur'), findsOneWidget);
    final start = find.byKey(const ValueKey('lesson_target'));
    await tester.tap(toggle);
    await pumpFrames(tester);
    expect(start, findsNothing);
    await tester.tap(find.byKey(const ValueKey('lesson_tool_0')));
    await pumpFrames(tester);
    expect(start, findsOneWidget);
    await tester.tap(toggle);
    await pumpFrames(tester);
    expect(start, findsNothing);
    await tester.tap(toggle);
    await pumpFrames(tester);
    await tester.tapAt(tester.getCenter(start));
    await pumpFrames(tester);
    expect(doneFinder, findsNothing);
    final end = tester.getCenter(find.byKey(const ValueKey('lesson_target_2')));
    final drag = await tester.startGesture(tester.getCenter(start));
    await drag.moveTo(
      tester.getCenter(find.byKey(const ValueKey('lesson_target_1'))),
    );
    await pumpFrames(tester, 2);
    await drag.moveTo(end);
    await drag.up();
    await pumpFrames(tester);
    expect(
      (await SharedPreferences.getInstance()).containsKey(
        'settings_swipe_fill',
      ),
      isFalse,
    );
    expect(doneFinder, findsOneWidget);
    await tester.tap(doneFinder);
    await pumpFrames(tester, 8);

    expect(find.byKey(const ValueKey('mode_tutorial')), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      expect(key.startsWith('record:'), isFalse);
      expect(key.startsWith('hex_record:'), isFalse);
      expect(key.startsWith('nanogram_run:'), isFalse);
      expect(key.startsWith('free_v1_'), isFalse);
    }
  }

  testWidgets('Nanogram tutorial flow', (tester) async {
    await runTutorialFlow(tester, hexMode: false);
  });

  testWidgets('Hex tutorial flow', (tester) async {
    await runTutorialFlow(tester, hexMode: true);
  });
}
