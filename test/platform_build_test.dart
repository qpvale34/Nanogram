import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/screens/puzzle_screen.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';

void main() {
  for (final puzzle in kBuiltInPuzzles) {
    testWidgets('Build ${puzzle.title} directly on the platform', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final solved = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PuzzleScreen(puzzle: puzzle, onPuzzleSolved: solved.add),
          ),
        ),
      );
      final canvas = find.byType(VoxelCanvas3D);
      for (int layer = 0; layer < puzzle.height; layer++) {
        for (int col = 0; col < puzzle.size; col++) {
          final ore = puzzle.layers[layer].single[col];
          if (ore == null) continue;
          expect(tester.widget<VoxelCanvas3D>(canvas).selectedLayer, layer);
          await tester.tap(find.byKey(ValueKey('ore_tray_${ore.name}')));
          await tester.pump();
          final point = tester
              .state<VoxelCanvas3DState>(canvas)
              .getPlatformSlotScreenCenter(col)!;
          await tester.tapAt(tester.getTopLeft(canvas) + point);
          await tester.pump();
        }
      }
      expect(solved, [puzzle.id]);
      expect(find.text('Tekrar Oyna'), findsOneWidget);
    });
  }
}
