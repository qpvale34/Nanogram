import 'still_menu.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/screens/home_shell.dart';
import 'package:reklam_getirisi_uygulamasi/services/premium_pass.dart';
import 'package:reklam_getirisi_uygulamasi/services/sample_ads.dart';
import 'package:reklam_getirisi_uygulamasi/settings/game_settings.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/reward_offer.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  stillMenu();
  final yes = find.byKey(const ValueKey('reward_yes'));
  final no = find.byKey(const ValueKey('reward_no'));
  final renewal = find.byKey(const ValueKey('renewal_offer'));

  testWidgets('Stage video requires consent and one earned reward', (
    tester,
  ) async {
    final outcomes = [
      RewardResult.skipped,
      RewardResult.unavailable,
      RewardResult.earned,
    ];
    var grants = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showRewardOffer(
              context,
              stage: 2,
              game: 'Nanogram 3D',
              watchAd: () async => outcomes.removeAt(0),
              grant: () async {
                grants++;
              },
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(no);
    await tester.pumpAndSettle();
    expect(outcomes, hasLength(3));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(yes);
      await tester.pumpAndSettle();
      expect(grants, 0);
      expect(yes, findsOneWidget);
    }
    await tester.tap(yes);
    await tester.pumpAndSettle();
    expect(grants, 1);
    expect(yes, findsNothing);
  });

  testWidgets(
    'Declining renewal keeps the stage playable and restores optional support',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'last_player': 'ADA',
        'completed_trophies:ADA': ['heart', 'crystal', 'crown'],
        PremiumPass.key: tester.binding.clock
            .now()
            .add(const Duration(minutes: 1))
            .millisecondsSinceEpoch,
      });
      final pass = PremiumPass(clock: tester.binding.clock.now);
      final settings = GameSettingsController();
      addTearDown(pass.dispose);
      addTearDown(settings.dispose);
      await pass.restore();
      await tester.pumpWidget(
        GameSettingsScope(
          controller: settings,
          child: MaterialApp(
            home: HomeShell(
              pass: pass,
              watchAd: () async => RewardResult.earned,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final key in [
        'menu_new_game_button',
        'mode_continue',
        'saved_player_ADA',
      ]) {
        final button = find.byKey(ValueKey(key));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      final stage = find.textContaining('Stage 2 · 1/3');
      expect(stage, findsOneWidget);
      await tester.pump(pass.remaining);
      await tester.pumpAndSettle();
      expect(renewal, findsOneWidget);
      await tester.tap(no);
      await tester.pumpAndSettle();
      expect(stage, findsOneWidget);
      expect(pass.active, isFalse);
      await tester.tap(find.byKey(const ValueKey('game_support')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('support_watch')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('premium_success')), findsOneWidget);
      expect(find.text('Teşekkürler!'), findsOneWidget);
      final done = find.byKey(const ValueKey('premium_done'));
      await tester.ensureVisible(done);
      await tester.tap(done);
      await tester.pumpAndSettle();
      expect(stage, findsOneWidget);
      expect(pass.active, isTrue);
      expect(pass.remaining.inMinutes, 29);
      await tester.pump(pass.remaining);
      await tester.pumpAndSettle();
      expect(renewal, findsOneWidget);
      await tester.tap(no);
      await tester.pumpAndSettle();
      expect(stage, findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Expiry offers one extension, decline restores free access', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final pass = PremiumPass(clock: tester.binding.clock.now);
    final settings = GameSettingsController();
    addTearDown(pass.dispose);
    addTearDown(settings.dispose);
    await pass.grantReward();
    int watched = 0;
    await tester.pumpWidget(
      GameSettingsScope(
        controller: settings,
        child: MaterialApp(
          home: HomeShell(
            pass: pass,
            watchAd: () async {
              watched++;
              return RewardResult.earned;
            },
          ),
        ),
      ),
    );
    await tester.pump(const Duration(minutes: 29, seconds: 59));
    expect(renewal, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(renewal, findsOneWidget);
    expect(pass.active, isFalse);
    expect(watched, 0);
    await tester.tap(yes);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('premium_success')), findsOneWidget);
    expect(find.text('Teşekkürler!'), findsOneWidget);
    expect(
      pass.remaining,
      PremiumPass.duration - const Duration(milliseconds: 300),
    );
    final done = find.byKey(const ValueKey('premium_done'));
    await tester.ensureVisible(done);
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(renewal, findsNothing);
    await tester.pump(PremiumPass.duration);
    await tester.pumpAndSettle();
    expect(renewal, findsOneWidget);
    await tester.tap(no);
    await tester.pumpAndSettle();
    expect(watched, 1);
    expect(pass.active, isFalse);
    expect(pass.renewalDue, isFalse);
    expect(
      (await SharedPreferences.getInstance()).containsKey(PremiumPass.key),
      isFalse,
    );
    await tester.pumpWidget(const SizedBox());
  });
}
