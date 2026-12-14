import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_model.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'advanced ores keep their own colors without expanding the Nanogram tray',
    () async {
      expect(nanogramOres, hasLength(10));
      for (final ore in [
        OreType.copper,
        OreType.jade,
        OreType.silver,
        OreType.garnet,
      ]) {
        expect(nanogramOres, isNot(contains(ore)));
        final icon = await FreeMesh.icon((ore, BlockShape.hexagon));
        expect(
          icon.materials.single.baseColor,
          ore.baseColor,
          reason: ore.label,
        );
      }
    },
  );

  test('Preview, placed Sculta pieces and tray share materials and cell coordinates', () async {
    final shapes = <BlockShape>{};
    for (final model in blueprints) {
      final scene = await FreeMesh.load(model);
      expect(
        scene.base.materials.map((m) => m.name),
        containsAll(['slate_matte', 'gold_trim']),
      );
      var count = scene.base.triangles.length;
      var offset = scene.base.vertices.length;
      for (final entry in model.cells.entries) {
        final (x, y, z) = entry.key;
        final piece = entry.value;
        final mesh = scene.pieces[piece]!;
        final icon = await FreeMesh.icon(piece.tool);
        if (shapes.add(piece.$2)) {
          final asset = await GlbLoader.fromAsset(
            'assets/models/free_${piece.$2.name}.glb',
          );
          expect(icon.triangles.length, asset.triangles.length);
          expect(icon.triangles, isNotEmpty);
        }
        expect(mesh.materials.single, same(icon.materials.single));
        expect(
          scene.full.materials[scene.full.triangles[count].materialIndex],
          same(icon.materials.single),
        );
        for (var axis = 0; axis < 3; axis++) {
          final local =
              mesh.vertices[axis] * mesh.normRadius + mesh.normCenter[axis];
          final raw =
              scene.full.vertices[offset + axis] * scene.full.normRadius +
              scene.full.normCenter[axis];
          expect(
            raw,
            closeTo(
              ([x, y, z][axis] + local) * .22 + (axis == 1 ? 0.65 : 0),
              1e-6,
            ),
          );
        }
        offset += mesh.vertices.length;
        count += mesh.triangles.length;
      }
      expect(scene.full.triangles.length, count);
      expect(scene.full.vertices.length, offset);
    }
    expect(shapes, containsAll(BlockShape.values));
  });
}
