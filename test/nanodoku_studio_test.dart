import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/voxel_canvas_3d.dart';

void main() {
  testWidgets('Studio board retains projected targets in both camera views', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() => TrophyBlocks.forOre(OreType.ruby));
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(key: key, child: const Nanogram3DApp.nanodoku()),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) async {
      if (Platform.environment['GITHUB_ACTIONS'] != 'true') return;
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final frame = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await frame.toByteData(format: ui.ImageByteFormat.png);
        frame.dispose();
        final file = File('build/nanodoku-samples/$name.png');
        await file.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
      });
    }

    await capture('islands');
    await tester.tap(find.byKey(const ValueKey('nano_play')));
    await tester.pumpAndSettle();
    final cell = find.byKey(const ValueKey('nano_cell_24'));
    final y = tester.getCenter(cell).dy;
    expect(find.byType(VoxelTable), findsOneWidget);
    await tester.longPress(find.byKey(const ValueKey('nano_cell_0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nano_cat_0')), findsOneWidget);
    await capture('studio');
    await tester.tap(find.byKey(const ValueKey('nano_view')));
    await tester.pumpAndSettle();
    expect(tester.getCenter(cell).dy, greaterThan(y));
    await tester.tap(cell);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nano_mark_24')), findsOneWidget);
    await capture('overhead');
  });
}
