import 'package:reklam_getirisi_uygulamasi/free/free_store.dart';
import 'package:flutter/material.dart';
import 'package:reklam_getirisi_uygulamasi/settings/game_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_screen.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'FreeScreen model arrows, rotation, placement, persistence and reset',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(() async {
        await Future.wait(blueprints.take(2).map(FreeMesh.load));
      });
      final first = blueprints.first;
      final store = FreeStore('TestPlayer');
      await store.save(first, first.cells.keys.toSet());
      await store.delete(first);
      await tester.pumpWidget(
        const MaterialApp(home: FreeScreen(player: 'TestPlayer')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FreeView), findsOneWidget);
      expect(find.text('Hekzagram 3D · TestPlayer'), findsOneWidget);
      expect(find.text('1/${blueprints.length} kupa'), findsOneWidget);
      expect(find.byKey(const ValueKey('home_menu_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('game_shop')), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      final initialView = tester.widget<FreeView>(find.byType(FreeView));
      final initialModel = initialView.model;
      expect(initialModel.id, blueprints.first.id);
      expect(initialView.tool, isNull);

      expect(find.byKey(const ValueKey('random_model')), findsNothing);
      expect(find.byKey(const ValueKey('hex_stages')), findsNothing);
      expect(find.byKey(const ValueKey('side_front')), findsNothing);
      expect(find.byIcon(Icons.restart_alt), findsNothing);
      expect(find.byKey(const ValueKey('elapsed_time')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('rotation_toggle')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<FreeView>(find.byType(FreeView)).rotating, isTrue);
      expect(find.byIcon(Icons.pause), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('rotation_toggle')));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byKey(const ValueKey('next_puzzle')));
      await tester.pumpAndSettle();
      expect(find.text('Yeni bloklar eklendi'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('new_blocks_done')));
      await tester.pumpAndSettle();
      expect(tester.widget<FreeView>(find.byType(FreeView)).rotating, isFalse);
      expect(find.textContaining('Stage 1 · 2/3'), findsOneWidget);
      final nextModel = tester.widget<FreeView>(find.byType(FreeView)).model;
      expect(nextModel.id, isNot(initialModel.id));

      await tester.tap(find.byKey(const ValueKey('prev_puzzle')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<FreeView>(find.byType(FreeView)).model.id,
        initialModel.id,
      );

      await tester.tap(find.byKey(const ValueKey('next_puzzle')));
      await tester.pumpAndSettle();
      final activeModel = tester.widget<FreeView>(find.byType(FreeView)).model;
      expect(find.byKey(const ValueKey('new_blocks_popup')), findsNothing);

      final box = tester.renderObject<RenderBox>(find.byType(FreeView));
      final proj = FreeProjection(activeModel, box.size, 0.52, 0.36);
      final targetEntry = activeModel.cells.entries.firstWhere(
        (e) => proj.pick(proj.centerOf(e.key)) == e.key,
      );
      final targetCell = targetEntry.key;
      final targetTool = (targetEntry.value.$1, targetEntry.value.$2);
      final tapPos = box.localToGlobal(proj.centerOf(targetCell));

      // Placement requires an explicitly selected tool.
      await tester.tapAt(tapPos);
      await tester.pumpAndSettle();
      expect(tester.widget<FreeView>(find.byType(FreeView)).placed, isEmpty);

      expect(tester.widget<FreeView>(find.byType(FreeView)).tool, isNull);

      final toolFinder = find.byKey(
        ValueKey('free_piece_${targetTool.$1.name}_${targetTool.$2.name}'),
      );
      await tester.scrollUntilVisible(
        toolFinder,
        100.0,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('free_tray')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(toolFinder);
      await tester.pumpAndSettle();
      expect(tester.widget<FreeView>(find.byType(FreeView)).tool, targetTool);

      final wrong = activeModel.cells.entries.firstWhere(
        (e) =>
            (e.value.$1, e.value.$2) != targetTool &&
            proj.pick(proj.centerOf(e.key)) == e.key,
      );
      await tester.tapAt(box.localToGlobal(proj.centerOf(wrong.key)));
      await tester.pump(const Duration(milliseconds: 340));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('PATLADI!'), findsOneWidget);
      await tester.tap(find.text('Tekrar Dene'));
      await tester.pumpAndSettle();
      final rejected = tester.widget<FreeView>(find.byType(FreeView));
      expect(rejected.placed, isEmpty);
      expect(rejected.tool, targetTool);

      await tester.tapAt(tapPos);
      await tester.pumpAndSettle();
      final placedView = tester.widget<FreeView>(find.byType(FreeView));
      final placedCount = placedView.placed.length;
      expect(placedView.placed, {targetCell});
      expect(placedView.tool, targetTool);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        const MaterialApp(home: FreeScreen(player: 'TestPlayer')),
      );
      await tester.pumpAndSettle();

      final reopenedView = tester.widget<FreeView>(find.byType(FreeView));
      expect(reopenedView.model.id, activeModel.id);
      expect(reopenedView.placed.length, placedCount);

      await tester.tap(find.byKey(const ValueKey('bench_tools')));
      await tester.pumpAndSettle();
      expect(find.text('Aşamalar ve kayıtlar'), findsOneWidget);
      expect(find.text('Sıfırdan başla'), findsOneWidget);
      expect(find.text('Hızlı Çöz'), findsOneWidget);
      expect(find.text('İpucu'), findsNothing);
      expect(find.text('Kamerayı sıfırla'), findsNothing);
      await tester.tap(find.text('Sıfırdan başla'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Sıfırdan başla'));
      await tester.pumpAndSettle();

      expect(tester.widget<FreeView>(find.byType(FreeView)).placed, isEmpty);
    },
  );

  testWidgets(
    'FreeScreen trophy_preview_hold shows Glb3DViewer and closes on release',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(() => FreeMesh.load(blueprints.first));
      final settings = GameSettingsController();
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        GameSettingsScope(
          controller: settings,
          child: const MaterialApp(home: FreeScreen(player: 'TestPlayer')),
        ),
      );
      await tester.pumpAndSettle();
      final toggle = find.byKey(const ValueKey('swipe_fill_toggle'));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<FreeView>(find.byType(FreeView)).onStroke, isNull);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(
        tester.widget<FreeView>(find.byType(FreeView)).onStroke,
        isNotNull,
      );
      expect(find.byType(Glb3DViewer), findsNothing);

      final holdFinder = find.byKey(const ValueKey('trophy_preview_hold'));
      expect(holdFinder, findsOneWidget);

      final gesture = await tester.startGesture(tester.getCenter(holdFinder));
      await tester.pump();

      expect(find.byType(Glb3DViewer), findsOneWidget);

      final viewer = tester.widget<Glb3DViewer>(find.byType(Glb3DViewer));
      expect(viewer.autoRotate, isTrue);
      final state = tester.state<Glb3DViewerState>(find.byType(Glb3DViewer));
      expect(state.orientation, (0.0, .22));
      await tester.pump(const Duration(milliseconds: 999));
      expect(state.orientation, (0.0, .22));
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(state.orientation.$1, greaterThan(0));
      expect(state.orientation.$2, .22);
      expect(state.zoom, Glb3DViewer.maxZoom);
      expect(viewer.initialZoom, Glb3DViewer.maxZoom);
      expect(viewer.mesh, same((await FreeMesh.load(blueprints.first)).full));
      final drag = await tester.startGesture(
        tester.getCenter(find.byType(Glb3DViewer)),
      );
      await drag.moveBy(const Offset(64, 22));
      await tester.pump();
      await drag.up();
      final manual = state.orientation;
      await tester.pump(const Duration(milliseconds: 1200));
      expect(state.orientation, manual);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(Glb3DViewer), findsOneWidget);
      expect(tester.widget<FreeView>(find.byType(FreeView)).placed, isEmpty);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.byType(Glb3DViewer), findsNothing);
    },
  );
}
