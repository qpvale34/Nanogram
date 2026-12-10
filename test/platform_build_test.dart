import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/screens/puzzle_screen.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Palette uses the trophy mesh and finish for every playable ore',
    () async {
      for (final puzzle in kBuiltInPuzzles) {
        final mesh = await GlbLoader.fromAsset(puzzle.glbAssetPath);
        for (final ore in puzzle.requiredOreCounts.keys) {
          final block = await TrophyBlocks.forOre(ore, puzzleId: puzzle.id);
          expect(block.triangles, isNotEmpty);
          final face = mesh.triangles.firstWhere((face) {
            final cell = mesh.stageCellForTriangle(face);
            return cell >= 0 &&
                puzzle.layers[cell ~/ puzzle.size].single[cell % puzzle.size] ==
                    ore;
          });
          final original = mesh.materials[face.materialIndex];
          expect(block.materials.single, same(original));
          final cell = mesh.stageCellForTriangle(face);
          final originalFaces = mesh.triangles.where(
            (tri) => mesh.stageCellForTriangle(tri) == cell,
          );
          expect(block.triangles.length, originalFaces.length);
        }
      }
    },
  );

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
      for (final row in [4, 0, 2, 1, 3]) {
        for (int col = 0; col < puzzle.size; col++) {
          final ore = puzzle.layers[row].single[col];
          if (ore == null) continue;
          await tester.tap(find.byKey(ValueKey('ore_tray_${ore.name}')));
          await tester.pump();
          final point = tester
              .state<VoxelCanvas3DState>(canvas)
              .getPlatformCellScreenCenter(row, col)!;
          await tester.tapAt(tester.getTopLeft(canvas) + point);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 170));
          expect(tester.widget<VoxelCanvas3D>(canvas).pendingCell, (row, col));
          expect(tester.widget<VoxelCanvas3D>(canvas).placed[row][col], isNull);
          await tester.pump(const Duration(milliseconds: 186));
          expect(tester.widget<VoxelCanvas3D>(canvas).placed[row][col], ore);
        }
      }
      expect(solved, [puzzle.id]);
      expect(find.text('Tekrar Oyna'), findsOneWidget);
    });
  }
}
