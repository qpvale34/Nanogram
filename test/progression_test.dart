import 'still_menu.dart';

import 'package:reklam_getirisi_uygulamasi/edition.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_store.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';
import 'package:reklam_getirisi_uygulamasi/services/game_data_reset.dart';
import 'package:reklam_getirisi_uygulamasi/services/premium_pass.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/neon_menu_button.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/stage_controls.dart';

void main() {
  stillMenu();
  test('Missing predecessors lock later models even with a legacy win', () {
    const items = ['a', 'b', 'c', 'd', 'e', 'f'];
    for (int i = 0; i < items.length; i++) {
      final completed = items.take(i).toSet()..add('f');
      for (int j = 0; j < items.length; j++) {
        expect(canStartModel(items, items[j], completed.contains), j <= i);
      }
    }
  });

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> launchOffline(WidgetTester tester) async {
    await tester.pumpWidget(const Nanogram3DApp(showAds: true));
    await tester.pumpAndSettle();
    // No native AdMob plugin in a widget test. Exercise its offline timeout.
    await tester.pump(const Duration(seconds: 33));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Clearing a mode disables only its Continue before and after restart',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'last_player': 'ADA',
        'free_player': 'ELA',
      });
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pumpAndSettle();
      Future<void> check(String key, bool enabled) async {
        await tap(tester, key);
        final item = find.byKey(const ValueKey('mode_continue'));
        expect(tester.widget<NeonMenuButton>(item).enabled, enabled);
        if (!enabled) {
          await tester.tap(item);
          await tester.pumpAndSettle();
          expect(item, findsOneWidget);
        }
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }

      final key = isHexApp ? 'free_mode_button' : 'menu_new_game_button';
      await check(key, true);
      await GameDataReset.clear(hex: isHexApp);
      await tester.pumpAndSettle();
      await check(key, false);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pumpAndSettle();
      await check(key, false);
    },
  );

  if (isHexApp) {
    testWidgets('Hekzagram has no ad on placement or restore', (tester) async {
      SharedPreferences.setMockInitialValues({'free_player': 'ADA'});
      final store = FreeStore('ADA');
      final model = blueprints.first;
      final last = model.cells.entries.first;
      await store.save(model, model.cells.keys.toSet()..remove(last.key));
      await store.select(model);
      await tester.runAsync(() => FreeMesh.load(model));
      await launchOffline(tester);
      await tap(tester, 'free_mode_button');
      await tap(tester, 'mode_continue');
      await tap(tester, 'saved_player_ADA');
      await tap(
        tester,
        'free_piece_${last.value.$1.name}_${last.value.$2.name}',
      );
      tester.widget<FreeView>(find.byType(FreeView)).onCell(last.key);
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('stage_offer')), findsNothing);
      expect(find.byKey(const ValueKey('hex_next')), findsOneWidget);
      await tap(tester, 'home_menu_button');
      await tap(tester, 'free_mode_button');
      await tap(tester, 'mode_continue');
      await tap(tester, 'saved_player_ADA');
      expect(find.byKey(const ValueKey('stage_offer')), findsNothing);
      expect(find.byKey(const ValueKey('hex_next')), findsOneWidget);
    });
  }

  if (!isHexApp) {
    for (final premium in [false, true]) {
      testWidgets('Nanogram locks, completion and ad, premium=$premium', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(360, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        SharedPreferences.setMockInitialValues({
          'last_player': 'ADA',
          if (premium)
            PremiumPass.key: DateTime.now()
                .add(const Duration(minutes: 15))
                .millisecondsSinceEpoch,
        });
        await launchOffline(tester);
        await tap(tester, 'menu_new_game_button');
        await tap(tester, 'mode_continue');
        await tap(tester, 'saved_player_ADA');
        final arrow = find.byKey(const ValueKey('next_puzzle'));
        expect(tester.widget<IconButton>(arrow).onPressed, isNull);
        await tap(tester, 'bench_tools');
        await tester.tap(find.text('Aşamalar ve kayıtlar'));
        await tester.pumpAndSettle();
        final second = find.byKey(const ValueKey('nano_model_crystal'));
        expect(tester.widget<ListTile>(second).enabled, isFalse);
        expect(
          find.descendant(
            of: second,
            matching: find.byIcon(Icons.lock_outline),
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widgetList<StageHeading>(find.byType(StageHeading))
              .first
              .locked,
          isFalse,
        );
        expect(
          tester
              .widgetList<StageHeading>(find.byType(StageHeading))
              .elementAt(1)
              .locked,
          isTrue,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tap(tester, 'bench_tools');
        await tester.tap(find.text('Hızlı Çöz'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('stage_offer')), findsNothing);
        expect(tester.widget<IconButton>(arrow).onPressed, isNotNull);
        await tap(tester, 'next_puzzle');
        expect(find.textContaining('Stage 1 · 2/3'), findsOneWidget);
        expect(tester.widget<IconButton>(arrow).onPressed, isNull);
      });
    }
  }
}
