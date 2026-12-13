import 'package:shared_preferences/shared_preferences.dart';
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
            final cell = mesh.stageCellForTriangle(face, gridSize: puzzle.size);
            return cell >= 0 &&
                puzzle.layers[cell ~/ puzzle.size].single[cell % puzzle.size] ==
                    ore;
          });
          final original = mesh.materials[face.materialIndex];
          expect(block.materials.single, same(original));
          final cell = mesh.stageCellForTriangle(face, gridSize: puzzle.size);
          final originalFaces = mesh.triangles.where(
            (tri) =>
                mesh.stageCellForTriangle(tri, gridSize: puzzle.size) == cell,
          );
          expect(block.triangles.length, originalFaces.length);
          expect(
            originalFaces.length,
            44,
            reason: "${puzzle.id}: full beveled cube, not a detached face",
          );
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
      final key = 'record:OYU:${puzzle.id}';
      SharedPreferences.setMockInitialValues(
        puzzle.id == 'heart' ? {key: 9999} : {},
      );
      final solved = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PuzzleScreen(
              puzzle: puzzle,
              premium: true,
              onPuzzleSolved: solved.add,
            ),
          ),
        ),
      );
      final canvas = find.byType(VoxelCanvas3D);
      for (final row in List.generate(
        puzzle.height,
        (i) => puzzle.height - 1 - i,
      )) {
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
      await tester.pump();
      final prefs = await SharedPreferences.getInstance();
      if (puzzle.id == 'heart') {
        expect(prefs.getInt(key), 9999);
        expect(find.textContaining('En yüksek skor: 9999'), findsOneWidget);
      } else {
        expect(prefs.getInt(key), greaterThan(0));
      }
      expect(find.textContaining('Senin skorun:'), findsOneWidget);
      expect(find.textContaining('En yüksek skor:'), findsOneWidget);
      expect(
        find.textContaining('${puzzle.totalTargetCells} doğru'),
        findsOneWidget,
      );
      expect(find.text('Tekrar Oyna'), findsOneWidget);
    });
  }
}
