import 'package:reklam_getirisi_uygulamasi/free/hex_cup.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_screen.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_store.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/score_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'Hex campaign completion awards cup, records score, and replays',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = FreeStore('ADA');
      for (final b in blueprints.take(blueprints.length - 1)) {
        await store.save(b, b.cells.keys.toSet(), seconds: 10, errors: 2);
      }

      final last = blueprints.last;
      final missingEntry = last.cells.entries.first;
      final prefilled = last.cells.keys.toSet()..remove(missingEntry.key);
      await store.save(last, prefilled, seconds: 10, errors: 2);
      await store.select(last);

      await tester.runAsync(() async {
        for (final model in [blueprints.first, last, hexCup]) {
          await FreeMesh.load(model);
        }
      });

      await tester.pumpWidget(
        const MaterialApp(home: FreeScreen(player: 'ADA', premium: true)),
      );
      await tester.pumpAndSettle();

      final targetTool = (missingEntry.value.$1, missingEntry.value.$2);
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

      tester.widget<FreeView>(find.byType(FreeView)).onCell(missingEntry.key);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(Glb3DViewer), findsNothing);
      expect(
        tester.widget<FreeView>(find.byType(FreeView)).placed.length,
        last.cells.length,
      );

      expect(find.byKey(const ValueKey('hex_cup')), findsNothing);
      expect(find.byKey(const ValueKey('share_cup')), findsNothing);
      expect(find.textContaining('Senin skorun'), findsOneWidget);
      expect(find.byKey(const ValueKey('lift_cup')), findsOneWidget);
      expect(find.text('Kupayı Kaldır'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('share_model')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      final shared = tester.widget<ScorePreview>(find.byType(ScorePreview));
      expect(shared.player, 'ADA');
      expect(shared.modelId, last.id);
      expect(shared.hex, isTrue);
      expect(shared.score, greaterThan(0));
      expect(shared.seconds, isNotNull);
      expect(find.byKey(const ValueKey('send_score')), findsOneWidget);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('lift_cup')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byKey(const ValueKey('hex_cup')), findsOneWidget);
      expect(find.byType(Glb3DViewer), findsOneWidget);
      expect(find.textContaining('Senin skorun'), findsOneWidget);
      expect(
        find.textContaining('Aşamalar yeniden kilitlendi'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('share_cup')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('share_cup')));
      await tester.pump();
      for (int frame = 0; frame < 5; frame++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final preview = tester.widget<ScorePreview>(find.byType(ScorePreview));
      expect(preview.player, 'ADA');
      expect(preview.hex, isTrue);
      expect(preview.isCup, isTrue);
      expect(preview.score, await store.cupScore());
      await tester.binding.handlePopRoute();
      await tester.pump();
      for (int frame = 0; frame < 5; frame++) {
        await tester.pump(const Duration(milliseconds: 200));
      }

      expect(find.byType(ScorePreview), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      final record = prefs.getInt('hex_record:ADA:${last.id}');
      expect(preview.score, record);
      expect(record, isNotNull);
      expect(record, last.cells.length * 100 - 2 * 50 - 10 * 2);
      expect(find.textContaining('$record'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('hex_replay')));
      await tester.pumpAndSettle();

      final restarted = tester.widget<FreeView>(find.byType(FreeView));
      expect(restarted.placed, isEmpty);
      expect(restarted.model, blueprints.first);
      expect(
        (await store.loadRuns(blueprints)).values.every((r) => !r.won),
        isTrue,
      );
      expect(prefs.getInt('hex_record:ADA:${last.id}'), record);
      expect(find.byKey(const ValueKey('hex_cup')), findsOneWidget);
    },
  );

  testWidgets(
    'Stage transition offers support and quick solve preserves unranked progress',
    (tester) async {
      final store = FreeStore('ADA');
      final third = blueprints[2];
      for (final previous in blueprints.take(2)) {
        await store.save(previous, previous.cells.keys.toSet());
      }
      await store.select(third);
      await tester.runAsync(() async {
        await FreeMesh.load(third);
        await FreeMesh.load(blueprints[3]);
      });
      int requests = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: FreeScreen(
            player: 'ADA',
            onSupport: () async {
              requests++;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('next_puzzle')))
            .onPressed,
        isNull,
      );
      expect(requests, 0);
      expect(tester.widget<FreeView>(find.byType(FreeView)).model, third);
      await tester.tap(find.byKey(const ValueKey('bench_tools')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hızlı Çöz'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Senin skorun: 0'), findsOneWidget);
      expect(find.text('3/${blueprints.length} kupa'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('hex_next')));
      await tester.pumpAndSettle();
      expect(requests, 1);
      final run = (await store.loadRuns([third]))[third.id]!;
      expect(run.demo, isTrue);
      expect(run.won, isTrue);
      expect(run.best, isNull);
      expect(run.placed.length, third.cells.length);
      final popup = find.byKey(const ValueKey('new_blocks_done'));
      if (popup.evaluate().isNotEmpty) {
        await tester.tap(popup);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const ValueKey('prev_puzzle')));
      await tester.pumpAndSettle();
      expect(requests, 1);
      await tester.tap(find.byKey(const ValueKey('hex_replay')));
      await tester.pumpAndSettle();
      final replay = (await store.loadRuns([third]))[third.id]!;
      expect(replay.demo, isFalse);
      expect(replay.placed, isEmpty);
      expect(replay.won, isTrue);
    },
  );

  testWidgets('Stage 2 models are initially locked in stage list UI', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.runAsync(() => FreeMesh.load(blueprints.first));

    await tester.pumpWidget(const MaterialApp(home: FreeScreen(player: 'ADA')));
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('00:03'), findsOneWidget);
    expect(find.byKey(const ValueKey('hex_stages')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('bench_tools')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aşamalar ve kayıtlar'));
    await tester.pumpAndSettle();

    final modelTiles = tester.widgetList<ListTile>(
      find.byWidgetPredicate(
        (w) =>
            w is ListTile &&
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('hex_model_'),
      ),
    );
    expect(modelTiles.first.enabled, isTrue);
    final second = find.byKey(ValueKey('hex_model_${blueprints[1].id}'));
    expect(tester.widget<ListTile>(second).enabled, isFalse);
    expect(
      find.descendant(of: second, matching: find.byIcon(Icons.lock_outline)),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    Navigator.of(tester.element(find.byType(ListTile).first)).pop();
    await tester.pumpAndSettle();
    expect(find.text('00:03'), findsOneWidget);
  });

  testWidgets(
    'Finishing the third structure opens the next stage and resets its clock',
    (tester) async {
      final store = FreeStore('ADA');
      for (final b in blueprints.take(2)) {
        await store.save(b, b.cells.keys.toSet(), seconds: 12);
      }
      final b = blueprints[2];
      final first = b.cells.entries.first;
      await store.save(
        b,
        b.cells.keys.toSet()..remove(first.key),
        seconds: 24,
        errors: 2,
      );
      await store.select(b);
      await tester.runAsync(() async {
        await FreeMesh.load(blueprints[2]);
        await FreeMesh.load(blueprints[3]);
      });
      int requests = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, update) => FreeScreen(
              player: 'ADA',
              onSupport: () async {
                requests++;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final tool = find.byKey(
        ValueKey('free_piece_${first.value.$1.name}_${first.value.$2.name}'),
      );
      await tester.tap(tool);
      await tester.pumpAndSettle();
      tester.widget<FreeView>(find.byType(FreeView)).onCell(first.key);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('hex_cup')), findsNothing);
      expect(find.text('Stage 1 tamamlandı!'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('hex_next')));
      await tester.pumpAndSettle();
      expect(requests, 1);
      expect(find.byKey(const ValueKey('new_blocks_popup')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('new_blocks_done')));
      await tester.pumpAndSettle();
      final view = tester.widget<FreeView>(find.byType(FreeView));
      expect(view.model, blueprints[3]);
      expect(view.tool, isNull);
      expect(find.text('00:00'), findsOneWidget);
      expect(find.byKey(const ValueKey('elapsed_time')), findsOneWidget);
      expect(find.textContaining('Stage 2 · 1/3'), findsOneWidget);
      expect(find.textContaining('Senin skorun'), findsNothing);
    },
  );
}
