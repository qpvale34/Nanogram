import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';

void main() {
  testWidgets('Pinch and pan retain the selected cell on a 19 by 19 board', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 520));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final puzzle = kBuiltInPuzzles.last;
    final taps = <(int, int)>[];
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
            onPlatformCellTap: (row, col) => taps.add((row, col)),
            onStroke: taps.addAll,
          ),
        ),
      ),
    );
    final state = tester.state<VoxelCanvas3DState>(find.byType(VoxelCanvas3D));
    Offset center(int column) => state.getPlatformCellScreenCenter(9, column)!;
    double gap() => (center(10) - center(9)).distance;
    final initial = gap();
    final focus = center(9);
    final left = await tester.startGesture(
      focus - const Offset(30, 0),
      pointer: 1,
    );
    final right = await tester.startGesture(
      focus + const Offset(30, 0),
      pointer: 2,
    );
    await tester.pump();
    Future<void> spread(double radius, double dy) async {
      await left.moveTo(focus + Offset(-radius, dy));
      await right.moveTo(focus + Offset(radius, dy));
      await tester.pump();
    }

    await spread(55, 0);
    await spread(95, 0);
    await spread(120, 35);
    expect(gap(), greaterThan(initial * 1.5));
    final close = gap();
    await spread(75, 35);
    expect(gap(), lessThan(close));
    await left.up();
    await right.up();
    await tester.pump();
    expect(taps, isEmpty);
    await tester.tapAt(center(10));
    expect(taps, [(9, 10)]);
  });
}
