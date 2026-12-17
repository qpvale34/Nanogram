// Run with flutter test tool/render_benchmark.dart --reporter expanded.
// Measures framework frame production, not GPU time or device frame rate.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/settings/game_settings.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';

void main() {
  const capture = String.fromEnvironment('CAPTURE_DIR');
  testWidgets('Late-stage camera and sample rotation', (tester) async {
    final p = kBuiltInPuzzles.last;
    final h = blueprints.last;
    final nano = await tester.runAsync(
      () => GlbLoader.fromAsset(p.glbAssetPath),
    );
    final hex = await tester.runAsync(() => FreeMesh.load(h));
    await tester.runAsync(
      () => Future.wait([
        for (final ore in nanogramOres)
          TrophyBlocks.forOre(ore, puzzleId: p.id),
      ]),
    );
    Future<void> measure(
      String name,
      Widget child, {
      bool toggle = false,
    }) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 360,
              height: 500,
              child: RepaintBoundary(key: key, child: child),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      if (toggle) {
        await tester.tap(find.byKey(const ValueKey('rotation_toggle')));
      }
      await tester.pump();
      // Skip warmup. Advance a deterministic camera orbit per frame.
      final samples = <int>[];
      for (var frame = 0; frame < 48; frame++) {
        final clock = Stopwatch()..start();
        await tester.pump(const Duration(milliseconds: 125));
        clock.stop();
        if (frame >= 8) samples.add(clock.elapsedMicroseconds);
        if (capture.isNotEmpty && (frame == 10 || frame == 36)) {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage();
            try {
              final bytes = (await image.toByteData(
                format: ui.ImageByteFormat.rawRgba,
              ))!;
              final file = File('$capture/$name-$frame.rgba');
              await file.create(recursive: true);
              await file.writeAsBytes(
                bytes.buffer.asUint8List(
                  bytes.offsetInBytes,
                  bytes.lengthInBytes,
                ),
              );
            } finally {
              image.dispose();
            }
          });
        }
      }
      samples.sort();
      debugPrint('SCENE $name median_us=${samples[20]} p95_us=${samples[37]}');
      await tester.pumpWidget(const SizedBox.shrink());
    }

    final shaded = GameSettingsController()
      ..value = const GameSettings(hexSlots: true);
    addTearDown(shaded.dispose);
    for (final mode in ['empty', 'mixed', 'built']) {
      final fill = mode == 'built';
      final board = VoxelCanvas3D(
        puzzle: p,
        placed: [
          for (final layer in p.layers)
            [
              for (var x = 0; x < p.size; x++)
                if (fill || (mode == 'mixed' && x.isEven))
                  layer.single[x]
                else
                  null,
            ],
        ],
        pendingCell: null,
        pendingOre: null,
        placementProgress: 1,
        completed: false,
        explosion: null,
        onPlatformCellTap: (_, _) {},
      );
      await measure('nano-$mode', board, toggle: true);
      await measure(
        'nano-shaded-$mode',
        GameSettingsScope(controller: shaded, child: board),
        toggle: true,
      );
      await measure(
        'hex-$mode',
        FreeView(
          model: h,
          placed: {
            for (final cell in h.cells.keys)
              if (fill || (mode == 'mixed' && cell.$1.isEven)) cell,
          },
          tool: null,
          onCell: (_) {},
          rotating: true,
        ),
      );
    }
    for (final (name, mesh) in [
      ('nano-preview', nano!),
      ('hex-preview', hex!.full),
    ]) {
      await measure(
        name,
        Glb3DViewer.fromMesh(mesh: mesh, autoRotate: true, initialZoom: 1.55),
      );
    }
  });
}
