import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_model.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/screens/puzzle_screen.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
