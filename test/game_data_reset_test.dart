import 'still_menu.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/edition.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/services/game_data_reset.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object> _seedAllPrefs() => {
  'settings_language': 'en',
  'reward_until_ms': 1999999999999,
  // Nanogram 3D keys
  'last_player': 'ALI',
  'difficulty.nano.hard': true,
  'completed_trophies': ['heart', 'crystal', 'crown'],
  'record:ALI:heart': 120,
  'record:BOB:crown': 240,
  'best_score_heart': 120,
  'completed_trophies:ALI': ['heart', 'crystal'],
  'nanogram_run:ALI': '{"level":4}',
  'nanogram_slot:ALI:heart': 'ALI',
  'blocks_seen_v1:nano:ALI': ['1', '2', '3'],
  // Hexagram 3D keys
  'free_player': 'EVA',
  'difficulty.hex.hard': true,
  'free_v1_EVA_last_model': '{"level":5}',
  'free_v1_MAX_last_model': '{"level":2}',
  'hex_record:EVA:house': 500,
  'blocks_seen_v1:hex:EVA': ['4', '5'],
};

void main() {
  stillMenu();
  group('GameDataReset.clear', () {
    test('hex: false clears all Nanogram data and preserves Hex, language, and reward_until_ms', () async {
      SharedPreferences.setMockInitialValues(_seedAllPrefs());
      final beforeChanges = GameDataReset.changes.value;

      await GameDataReset.clear(hex: false);

      final prefs = await SharedPreferences.getInstance();
      // Nanogram keys removed
      expect(prefs.containsKey('last_player'), isFalse);
      expect(prefs.containsKey('difficulty.nano.hard'), isFalse);
      expect(prefs.containsKey('completed_trophies'), isFalse);
      expect(prefs.containsKey('record:ALI:heart'), isFalse);
      expect(prefs.containsKey('record:BOB:crown'), isFalse);
      expect(prefs.containsKey('best_score_heart'), isFalse);
      expect(prefs.containsKey('completed_trophies:ALI'), isFalse);
      expect(prefs.containsKey('nanogram_run:ALI'), isFalse);
      expect(prefs.containsKey('nanogram_slot:ALI:heart'), isFalse);
      expect(prefs.containsKey('blocks_seen_v1:nano:ALI'), isFalse);

      // Hexagram, language, and reward_until_ms preserved
      expect(prefs.getString('settings_language'), 'en');
      expect(prefs.getInt('reward_until_ms'), 1999999999999);
      expect(prefs.getString('free_player'), 'EVA');
      expect(prefs.getBool('difficulty.hex.hard'), isTrue);
      expect(prefs.getString('free_v1_EVA_last_model'), '{"level":5}');
      expect(prefs.getString('free_v1_MAX_last_model'), '{"level":2}');
      expect(prefs.getInt('hex_record:EVA:house'), 500);
      expect(prefs.getStringList('blocks_seen_v1:hex:EVA'), ['4', '5']);

      expect(GameDataReset.changes.value, -(beforeChanges.abs() + 1));
    });

    test('hex: true clears all Hexagram data and preserves Nano, language, and reward_until_ms', () async {
      SharedPreferences.setMockInitialValues(_seedAllPrefs());
      final beforeChanges = GameDataReset.changes.value;

      await GameDataReset.clear(hex: true);

      final prefs = await SharedPreferences.getInstance();
      // Hexagram keys removed
      expect(prefs.containsKey('free_player'), isFalse);
      expect(prefs.containsKey('difficulty.hex.hard'), isFalse);
      expect(prefs.containsKey('free_v1_EVA_last_model'), isFalse);
      expect(prefs.containsKey('free_v1_MAX_last_model'), isFalse);
      expect(prefs.containsKey('hex_record:EVA:house'), isFalse);
      expect(prefs.containsKey('blocks_seen_v1:hex:EVA'), isFalse);

      // Nanogram, language, and reward_until_ms preserved
      expect(prefs.getString('settings_language'), 'en');
      expect(prefs.getInt('reward_until_ms'), 1999999999999);
      expect(prefs.getString('last_player'), 'ALI');
      expect(prefs.getBool('difficulty.nano.hard'), isTrue);
      expect(prefs.getStringList('completed_trophies'), [
        'heart',
        'crystal',
        'crown',
      ]);
      expect(prefs.getInt('record:ALI:heart'), 120);
      expect(prefs.getInt('record:BOB:crown'), 240);
      expect(prefs.getInt('best_score_heart'), 120);
      expect(prefs.getStringList('completed_trophies:ALI'), [
        'heart',
        'crystal',
      ]);
      expect(prefs.getString('nanogram_run:ALI'), '{"level":4}');
      expect(prefs.getString('nanogram_slot:ALI:heart'), 'ALI');
      expect(prefs.getStringList('blocks_seen_v1:nano:ALI'), ['1', '2', '3']);

      expect(GameDataReset.changes.value, beforeChanges.abs() + 1);
    });
  });

  group('Settings reset flow', () {
    Future<void> openResetPage(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pumpAndSettle();

      final settingsButton = find.byKey(const ValueKey('menu_settings_button'));
      await tester.ensureVisible(settingsButton);
      await tester.tap(settingsButton);
      await tester.pumpAndSettle();

      expect(find.text('Colors'), findsNothing);
      final resetDataButton = find.byKey(const ValueKey('reset_data'));
      await tester.ensureVisible(resetDataButton);
      await tester.tap(resetDataButton);
      await tester.pumpAndSettle();
    }

    if (!isHexApp) {
      testWidgets(
        'reset_nano cancel preserves data, reset_confirm clears only Nano data',
        (tester) async {
          SharedPreferences.setMockInitialValues(_seedAllPrefs());
          await openResetPage(tester);

          // Tap reset_nano then cancel
          await tester.tap(find.byKey(const ValueKey('reset_nano')));
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('reset_confirm')), findsOneWidget);

          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();

          var prefs = await SharedPreferences.getInstance();
          expect(prefs.getString('last_player'), 'ALI');
          expect(prefs.getInt('record:BOB:crown'), 240);

          // Tap reset_nano then confirm
          await tester.tap(find.byKey(const ValueKey('reset_nano')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('reset_confirm')));
          await tester.pumpAndSettle();

          prefs = await SharedPreferences.getInstance();
          expect(prefs.containsKey('last_player'), isFalse);
          expect(prefs.containsKey('record:ALI:heart'), isFalse);
          expect(prefs.containsKey('record:BOB:crown'), isFalse);
          expect(prefs.containsKey('nanogram_run:ALI'), isFalse);
          expect(prefs.containsKey('blocks_seen_v1:nano:ALI'), isFalse);
          expect(prefs.getString('free_player'), 'EVA');
          expect(prefs.getInt('hex_record:EVA:house'), 500);
          expect(prefs.getString('settings_language'), 'en');
          expect(prefs.containsKey('reward_until_ms'), isFalse);
        },
      );
    }

    if (isHexApp) {
      testWidgets(
        'reset_hex cancel preserves data, reset_confirm clears only Hex data',
        (tester) async {
          SharedPreferences.setMockInitialValues(_seedAllPrefs());
          await openResetPage(tester);

          // Tap reset_hex then cancel
          await tester.tap(find.byKey(const ValueKey('reset_hex')));
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('reset_confirm')), findsOneWidget);

          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();

          var prefs = await SharedPreferences.getInstance();
          expect(prefs.getString('free_player'), 'EVA');
          expect(prefs.getInt('hex_record:EVA:house'), 500);

          // Tap reset_hex then confirm
          await tester.tap(find.byKey(const ValueKey('reset_hex')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('reset_confirm')));
          await tester.pumpAndSettle();

          prefs = await SharedPreferences.getInstance();
          expect(prefs.containsKey('free_player'), isFalse);
          expect(prefs.containsKey('free_v1_EVA_last_model'), isFalse);
          expect(prefs.containsKey('hex_record:EVA:house'), isFalse);
          expect(prefs.containsKey('blocks_seen_v1:hex:EVA'), isFalse);
          expect(prefs.getString('last_player'), 'ALI');
          expect(prefs.getInt('record:ALI:heart'), 120);
          expect(prefs.getString('settings_language'), 'en');
          expect(prefs.containsKey('reward_until_ms'), isFalse);
        },
      );
    }
  });
}
