import 'package:reklam_getirisi_uygulamasi/models/puzzle_checkpoint.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_screen.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/screens/puzzle_screen.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  for (final hard in [false, true]) {
    testWidgets('Hekzagram retry, save and undo (hard=$hard)', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final model = blueprints.first;
      await tester.runAsync(() => FreeMesh.load(model));
      final app = MaterialApp(
        home: FreeScreen(player: 'ADA', hard: hard),
      );
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      FreeView board() => tester.widget(find.byType(FreeView));
      const channel = MethodChannel('com.nanogram3d.app/game_audio');
      final cues = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'play') cues.add(call.arguments['cue'] as String);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final first = model.cells.entries.first;
      final tool = first.value;
      final wrong = model.cells.entries.firstWhere(
        (e) => e.value.$1 != tool.$1 || e.value.$2 != tool.$2,
      );
      await tester.tap(
        find.byKey(ValueKey('free_piece_${tool.$1.name}_${tool.$2.name}')),
      );
      await tester.pump();
      board().onCell(first.key);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 339));
      expect(cues, ['ore_select', 'placement_suspense']);
      await tester.pump(const Duration(milliseconds: 1));
      expect(cues.last, 'snap');
      await tester.pumpAndSettle();
      expect(board().placed, {first.key});
      board().onCell(wrong.key);
      await tester.pump();
      expect(board().pendingCell, wrong.key);
      await tester.pump(const Duration(milliseconds: 339));
      expect(board().explodingCell, isNull);
      await tester.pump(const Duration(milliseconds: 1));
      expect(board().explodingCell, wrong.key);
      expect(cues, [
        'ore_select',
        'placement_suspense',
        'snap',
        'placement_suspense',
        'fail_explosion',
      ]);
      await tester.pump(const Duration(milliseconds: 949));
      expect(board().placed, {first.key});
      await tester.pump(const Duration(milliseconds: 1));
      expect(board().placed, hard ? isEmpty : equals({first.key}));
      await tester.pump(const Duration(milliseconds: 49));
      expect(find.text('Tekrar Dene'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('PATLADI!'), findsOneWidget);
      await tester.tap(find.text('Tekrar Dene'));
      await tester.pumpAndSettle();
      final expected = hard ? isEmpty : equals({first.key});
      expect(board().placed, expected);
      final undo = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.undo_rounded),
      );
      expect(undo.onPressed, hard ? isNull : isNotNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      expect(board().placed, expected);
    });
  }

  testWidgets('Nanogram hard clears blocks and checkpoint, retains error', (
    tester,
  ) async {
    final puzzle = kBuiltInPuzzles.first;
    String? checkpoint;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PuzzleScreen(
            puzzle: puzzle,
            hard: true,
            onCheckpoint: (v) => checkpoint = v,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    VoxelCanvas3D board() => tester.widget(find.byType(VoxelCanvas3D));
    board().onPlatformCellTap(0, 2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(board().placed[0][2], OreType.ruby);
    board().onPlatformCellTap(0, 0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(board().explosion, isNotNull);
    expect(board().placed[0][2], OreType.ruby);
    await tester.pump(const Duration(milliseconds: 949));
    expect(board().placed[0][2], OreType.ruby);
    await tester.pump(const Duration(milliseconds: 1));
    expect(board().placed[0][2], isNull);
    expect(find.text('Tekrar Dene'), findsNothing);
    final saved = PuzzleCheckpoint.tryDecode(checkpoint, puzzle)!;
    expect(saved.correct, 0);
    expect(saved.errors, 1);
    expect(saved.placed[0][2], isNull);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Tekrar Dene'));
    await tester.pump();
    expect(board().explosion, isNull);
  });
}
