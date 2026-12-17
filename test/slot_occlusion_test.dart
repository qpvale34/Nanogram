import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/settings/game_settings.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';

void main() {
  // Reproduce the 7-wide green row with a black center in the reported image.
  // The next empty row must uniformly cover the rear strip of each top face,
  // never only one of the two triangles that make up that strip.
  for (final shaded in [false, true]) {
    testWidgets('Tree row has no triangular slot cuts (shaded: $shaded)', (
      tester,
    ) async {
      final puzzle = kBuiltInPuzzles.firstWhere((p) => p.id == 'tree');
      await tester.runAsync(() => GlbLoader.fromAsset(puzzle.glbAssetPath));
      final boundary = GlobalKey();
      final settings = GameSettingsController()
        ..value = GameSettings(hexSlots: shaded);
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        GameSettingsScope(
          controller: settings,
          child: MaterialApp(
            home: Center(
              child: SizedBox(
                width: 500,
                height: 590,
                child: RepaintBoundary(
                  key: boundary,
                  child: VoxelCanvas3D(
                    puzzle: puzzle,
                    placed: [
                      for (var row = 0; row < 7; row++)
                        row == 2
                            ? puzzle.layers[row].single
                            : List<OreType?>.filled(7, null),
                    ],
                    pendingCell: null,
                    pendingOre: null,
                    placementProgress: 1,
                    completed: false,
                    explosion: null,
                    onPlatformCellTap: (_, _) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final board = find.byType(VoxelCanvas3D);
      final state = tester.state<VoxelCanvas3DState>(board);
      Offset point(int r, int c) => state.getPlatformCellScreenCenter(r, c)!;
      for (final drag in [0.0, 60.0, -38.0]) {
        if (drag != 0) {
          await tester.drag(board, Offset(drag, 0));
          await tester.pump();
        }
        final yaw = state.cameraYaw;
        final x = point(2, 1) - point(2, 0);
        final y = point(3, 0) - point(2, 0);
        final scale = x.dx / math.cos(yaw);
        final z = Offset(-math.sin(yaw), math.cos(yaw) * math.sin(.25)) * scale;
        final image = await tester.runAsync(() async {
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final frame = await render.toImage(pixelRatio: 3);
          try {
            return (
              frame.width,
              (await frame.toByteData(format: ui.ImageByteFormat.rawRgba))!,
            );
          } finally {
            frame.dispose();
          }
        });
        int green(Offset p) => image!.$2.getUint8(
          ((p.dy * 3).floor() * image.$1 + (p.dx * 3).floor()) * 4 + 1,
        );
        int blue(Offset p) => image!.$2.getUint8(
          ((p.dy * 3).floor() * image.$1 + (p.dx * 3).floor()) * 4 + 2,
        );
        // Sample the middle of the projected overlap, away from side edges.
        final midX = -(.455 + .24) * math.tan(yaw) * .5;
        for (final c in [0, 1, 2, 4, 5, 6]) {
          final top = point(2, c) + y * (.1 / .22);
          final rear = [
            for (final dx in [-.12, -.06, .0, .06, .12])
              green(top + x * (midX + dx) - z * .24),
          ];
          if (!shaded) {
            final edge = point(3, c) - y * .44 + z * .43;
            for (final dx in [-.1, .0, .1]) {
              expect(
                blue(edge + x * dx),
                greaterThan(blue(top + z * .3) + 20),
                reason: 'Broken wire at $c, yaw $yaw',
              );
            }
          }
          final front = green(top + z * .3);
          expect(front, greaterThan(100), reason: 'Missing emerald at $c');
          for (final sample in rear) {
            if (shaded) {
              expect(
                sample,
                lessThan(front * .6),
                reason: 'Uncovered triangle at $c: $rear',
              );
            } else {
              expect(
                sample,
                closeTo(front, 8),
                reason: 'Broken face at $c: $rear',
              );
            }
          }
        }
      }
    });
  }
}
