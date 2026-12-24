import 'still_menu.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_store.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';
import 'package:reklam_getirisi_uygulamasi/services/premium_pass.dart';
import 'package:reklam_getirisi_uygulamasi/services/sample_ads.dart';

void main() {
  stillMenu();
  for (final hex in [false, true]) {
    testWidgets('Saved player selection and timed stage access, hex=$hex', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({
        'last_player': 'ECE',
        'free_player': 'CAN',
        'completed_trophies:ADA': ['heart', 'crystal', 'crown'],
        'stage_reward_v1:nano:ADA:2': true,
        'stage_reward_v1:hex:ADA:2': true,
      });
      final store = FreeStore('ADA');
      for (final model in blueprints.take(3)) {
        await store.save(model, model.cells.keys.toSet());
      }
      final saved = blueprints[3];
      await store.save(saved, {saved.cells.keys.first});
      await store.select(saved);
      if (hex) await tester.runAsync(() => FreeMesh.load(saved));
      int ads = 0;
      await tester.pumpWidget(
        Nanogram3DApp(
          watchAd: () async {
            ads++;
            return RewardResult.earned;
          },
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String key) async {
        final button = find.byKey(ValueKey(key));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      Future<void> resume() async {
        await tap(hex ? 'free_mode_button' : 'menu_new_game_button');
        await tap('mode_continue');
        expect(find.text('Kayıtlı oyuncular'), findsOneWidget);
        expect(find.text(hex ? 'CAN' : 'ECE'), findsOneWidget);
        expect(find.text(hex ? 'ECE' : 'CAN'), findsNothing);
        await tap('saved_player_ADA');
      }

      await resume();
      expect(find.byKey(const ValueKey('stage_offer')), findsOneWidget);
      expect(find.textContaining('30 dakika'), findsOneWidget);
      await tap('reward_no');
      expect(ads, 0);
      await resume();
      await tester.tap(find.byKey(const ValueKey('reward_yes')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Teşekkür'), findsOneWidget);
      await tap('premium_done');
      expect(ads, 1);
      expect(find.textContaining('Stage 2 · 1/3'), findsOneWidget);
      if (hex) {
        expect(tester.widget<FreeView>(find.byType(FreeView)).placed, {
          saved.cells.keys.first,
        });
      }
      final prefs = await SharedPreferences.getInstance();
      final end = DateTime.fromMillisecondsSinceEpoch(
        prefs.getInt(PremiumPass.key)!,
      );
      expect(
        end.difference(DateTime.now()).inSeconds,
        inInclusiveRange(1740, 1800),
      );
      await tap('home_menu_button');
      await resume();
      expect(find.byKey(const ValueKey('stage_offer')), findsNothing);
      expect(find.textContaining('Stage 2 · 1/3'), findsOneWidget);
      expect(ads, 1);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
