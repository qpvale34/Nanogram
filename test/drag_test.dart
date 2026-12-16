import 'package:flutter/material.dart';
import 'package:reklam_getirisi_uygulamasi/settings/game_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_model.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/screens/puzzle_screen.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Nanogram guides, empty marks and manual ore placement', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final settings = GameSettingsController();
    addTearDown(settings.dispose);
    String? checkpoint;
    await tester.pumpWidget(
      GameSettingsScope(
        controller: settings,
        child: MaterialApp(
          home: Scaffold(
            body: PuzzleScreen(
              puzzle: classicPuzzles.first,
              onCheckpoint: (v) => checkpoint = v,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('number_guides')), findsOneWidget);
    expect(find.byKey(const ValueKey('trophy_preview_hold')), findsNothing);
    final board = find.byType(VoxelCanvas3D);
    Offset point(int x) =>
        tester.getTopLeft(board) +
        tester
            .state<VoxelCanvas3DState>(board)
            .getPlatformCellScreenCenter(0, x)!;
    VoxelCanvas3D read() => tester.widget<VoxelCanvas3D>(board);
    await tester.tapAt(point(2));
    await tester.pumpAndSettle();
    expect(read().placed[0][2], isNull);
    await tester.tap(find.byKey(const ValueKey('ore_tray_x')));
    await tester.pump();
    await tester.tapAt(point(0));
    await tester.pumpAndSettle();
    expect(read().placed[0][0], crossMark);
    expect(checkpoint, contains('"X"'));
    await tester.tap(find.byKey(const ValueKey('ore_tray_obsidian')));
    await tester.pump();
    await tester.tapAt(point(2));
    await tester.pumpAndSettle();
    expect(read().placed[0][2], OreType.obsidian);
    await tester.tap(find.byKey(const ValueKey('bench_tools')));
    await tester.pumpAndSettle();
    expect(find.text('Örnek modeli döndür'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Workbench popup and swipe switch keep tap placement available', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final settings = GameSettingsController();
    addTearDown(settings.dispose);
    await tester.pumpWidget(
      GameSettingsScope(
        controller: settings,
        child: MaterialApp(
          home: Scaffold(body: PuzzleScreen(puzzle: kBuiltInPuzzles.first)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final thumb = find.byKey(const ValueKey('trophy_preview_hold'));
    expect(tester.getSize(thumb).height, greaterThan(40));
    final menu = find.byKey(const ValueKey('bench_tools'));
    expect(
      find.descendant(of: menu, matching: find.byIcon(Icons.more_vert)),
      findsOneWidget,
    );
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bench_dialog')), findsOneWidget);
    expect(find.text('Aşamalar ve kayıtlar'), findsOneWidget);
    expect(find.text('Sıfırdan başla'), findsOneWidget);
    expect(find.text('Hızlı Çöz'), findsOneWidget);
    await tester.tap(find.text('Örnek modeli döndür'));
    await tester.pumpAndSettle();
    expect(settings.value.autoRotatePreview, isFalse);
    await tester.tapAt(const Offset(8, 50));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bench_dialog')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('ore_tray_ruby')));
    await tester.pump();
    final toggle = find.byKey(const ValueKey('swipe_fill_toggle'));
    final board = find.byType(VoxelCanvas3D);
    VoxelCanvas3D read() => tester.widget<VoxelCanvas3D>(board);
    Offset point(int x) =>
        tester.getTopLeft(board) +
        tester
            .state<VoxelCanvas3DState>(board)
            .getPlatformCellScreenCenter(2, x)!;
    expect(read().onStroke, isNotNull);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(read().onStroke, isNull);
    final saved = GameSettingsController();
    await saved.load();
    expect(saved.value.swipeFill, isFalse);
    expect(saved.value.autoRotatePreview, isFalse);
    saved.dispose();
    final from = point(1);
    final finger = await tester.startGesture(from);
    await finger.moveBy(const Offset(21, 0));
    await finger.moveBy(const Offset(12, 0));
    await finger.up();
    await tester.pumpAndSettle();
    expect(read().placed[2].whereType<OreType>(), isEmpty);
    await tester.tapAt(point(2));
    await tester.pumpAndSettle();
    expect(read().placed[2][2], OreType.ruby);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(read().onStroke, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Fast swipe crosses all 19 slots in order', (tester) async {
    final puzzle = kBuiltInPuzzles.last;
    final hits = <(int, int)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VoxelCanvas3D(
            puzzle: puzzle,
            placed: List.generate(
              puzzle.height,
              (_) => List.filled(puzzle.size, null),
            ),
            pendingCell: null,
            pendingOre: null,
            placementProgress: 0,
            completed: false,
            explosion: null,
            onPlatformCellTap: (_, _) => fail('unexpected tap'),
            onStroke: hits.addAll,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final board = find.byType(VoxelCanvas3D);
    final state = tester.state<VoxelCanvas3DState>(board);
    Offset point(int x) =>
        tester.getTopLeft(board) + state.getPlatformCellScreenCenter(9, x)!;
    final swipe = await tester.startGesture(point(0));
    await swipe.moveTo(point(18));
    await swipe.up();
    expect(hits, List.generate(19, (x) => (9, x)));
  });

  testWidgets('Manual selection, fast fill, retracing and first error', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PuzzleScreen(puzzle: kBuiltInPuzzles.first)),
      ),
    );
    await tester.pumpAndSettle();
    final board = find.byType(VoxelCanvas3D);
    VoxelCanvas3D read() => tester.widget<VoxelCanvas3D>(board);
    Offset point(int row, int col) =>
        tester.getTopLeft(board) +
        tester
            .state<VoxelCanvas3DState>(board)
            .getPlatformCellScreenCenter(row, col)!;
    await tester.tapAt(point(2, 0));
    await tester.pumpAndSettle();
    expect(read().placed[2][0], isNull);
    await tester.tap(find.byKey(const ValueKey('ore_tray_ruby')));
    await tester.pump();
    final first = point(2, 0);
    final swipe = await tester.startGesture(first);
    await swipe.moveTo(point(2, 4));
    await tester.pump();
    await swipe.moveTo(first);
    await swipe.up();
    await tester.pump();
    expect(read().placed[2], List.filled(5, OreType.ruby));
    expect(point(2, 0), first);
    final wrong = await tester.startGesture(point(1, 2));
    await wrong.moveTo(point(1, 4));
    await wrong.up();
    await tester.pump();
    expect(read().placed[1][3], OreType.ruby);
    expect(read().pendingCell, (1, 4));
    await tester.pump(const Duration(milliseconds: 400));
    expect(read().explosion, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Hekzagram sweeps projected cells once and skips full slots', (
    tester,
  ) async {
    const piece = (OreType.ruby, BlockShape.cube, 0);
    final model = Blueprint('sweep', 'Sweep', {
      for (var x = -2; x <= 2; x++) (x, 0, 0): piece,
    });
    await tester.runAsync(() => FreeMesh.load(model));
    final hits = <Cell>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FreeView(
            model: model,
            placed: const {(0, 0, 0)},
            tool: piece.tool,
            onCell: (_) => fail('unexpected tap'),
            onStroke: hits.addAll,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final board = find.byType(FreeView);
    final view = FreeProjection(model, tester.getSize(board), .52, .36);
    Offset cell(int x) => tester.getTopLeft(board) + view.centerOf((x, 0, 0));
    final swipe = await tester.startGesture(cell(-2));
    await swipe.moveTo(cell(2));
    await swipe.moveTo(cell(-2));
    await swipe.up();
    expect(hits, [(-2, 0, 0), (-1, 0, 0), (1, 0, 0), (2, 0, 0)]);
  });
}
