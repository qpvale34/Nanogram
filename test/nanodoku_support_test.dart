import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/board.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/premium_access.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/quests.dart';
import 'package:reklam_getirisi_uygulamasi/services/sample_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final popup = find.byKey(const ValueKey('nano_support'));
  final banner = find.byKey(const ValueKey('nano_banner'));
  Future<void> tap(WidgetTester t, String id) async {
    final target = find.byKey(ValueKey(id));
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
  }

  Future<CatJournal> finishIsland(
    WidgetTester t, {
    Future<RewardResult> Function()? watch,
    List<String> purchases = const [],
    bool premium = false,
    int level = 6,
  }) async {
    final board = NanodokuBoard.forLevel(level);
    SharedPreferences.setMockInitialValues({
      'last_player': 'Ada',
      'nanodoku_v1:Ada': <String>[
        '$level',
        for (var r = 1; r < board.size; r++)
          'c${r * board.size + board.columns[r]}',
      ],
      PremiumAccess.playKey: purchases,
      if (premium) 'nanodoku_premium:nanodoku_v1:Ada:active': true,
    });
    final save = Campaign(await SharedPreferences.getInstance());
    await t.pumpWidget(
      Nanogram3DApp.nanodoku(
        showAds: true,
        watchAd: watch ?? () async => throw StateError('Unexpected ad'),
        banner: const SizedBox(height: 50),
      ),
    );
    await t.pumpAndSettle();
    final expected = PremiumAccess(save).active ? findsNothing : findsOneWidget;
    expect(banner, expected);
    await tap(t, 'nano_enter');
    expect(banner, expected);
    await tap(t, 'nano_play');
    expect(banner, findsNothing);
    final last = find.byKey(ValueKey('nano_cell_${board.columns.first}'));
    await t.ensureVisible(last);
    await t.longPress(last);
    await t.pumpAndSettle();
    await tap(t, 'nano_next');
    expect(save.unlocked, level + 1);
    return CatJournal(save);
  }

  testWidgets(
    'First crossing offers left video, right premium, skip underneath',
    (t) async {
      var calls = 0;
      final journal = await finishIsland(
        t,
        watch: () async {
          calls++;
          return RewardResult.earned;
        },
      );
      expect(popup, findsOneWidget);
      expect(banner, findsNothing);
      expect(calls, 0);
      final left = t.getRect(find.byKey(const ValueKey('nano_support_ad')));
      final right = t.getRect(
        find.byKey(const ValueKey('nano_support_premium')),
      );
      final skip = t.getRect(find.byKey(const ValueKey('nano_support_skip')));
      expect(left.right, lessThan(right.left));
      expect(skip.top, greaterThanOrEqualTo(right.bottom));
      final before = journal.yarn;
      await tap(t, 'nano_support_ad');
      expect(calls, 1);
      expect(popup, findsNothing);
      expect(banner, findsOneWidget);
      expect(CatJournal(journal.save).yarn, before + 1);
      await journal.grantSupportBonus();
      expect(journal.yarn, before + 1);
      final other = Campaign.forPlayer(journal.save.prefs, 'Ece');
      expect(CatJournal(other).yarn, 0);
      expect(CatJournal(other).supportOffered, isFalse);
    },
  );

  testWidgets('Skipped or unavailable ads award nothing and allow retry', (
    t,
  ) async {
    final results = [
      RewardResult.skipped,
      RewardResult.unavailable,
      RewardResult.earned,
    ];
    final journal = await finishIsland(
      t,
      watch: () async => results.removeAt(0),
    );
    final before = journal.yarn;
    for (var i = 0; i < 2; i++) {
      await tap(t, 'nano_support_ad');
      expect(popup, findsOneWidget);
      expect(journal.yarn, before);
    }
    await tap(t, 'nano_support_ad');
    expect(popup, findsNothing);
    expect(journal.yarn, before + 1);
  });

  testWidgets(
    'Skip remains available during loading and ignores late callbacks',
    (t) async {
      final result = Completer<RewardResult>();
      final journal = await finishIsland(t, watch: () => result.future);
      final before = journal.yarn;
      await tap(t, 'nano_support_ad');
      await tap(t, 'nano_support_skip');
      result.complete(RewardResult.earned);
      await t.pumpAndSettle();
      expect(journal.yarn, before);
      expect(popup, findsNothing);
      expect(banner, findsOneWidget);
    },
  );

  testWidgets(
    'Premium goes to bundle and activation removes banners immediately',
    (t) async {
      final journal = await finishIsland(t);
      await tap(t, 'nano_support_premium');
      expect(banner, findsNothing);
      expect(find.byKey(const ValueKey('nano_bundle_0')), findsOneWidget);
      expect(PremiumAccess(journal.save).active, isFalse);
      await tap(t, 'nano_bundle_0');
      await tap(t, 'shop_test_buy');
      expect(PremiumAccess(journal.save).active, isTrue);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(banner, findsNothing);
      expect(popup, findsNothing);
    },
  );

  for (final play in [false, true]) {
    testWidgets('Premium bypasses all ads (Play: $play)', (t) async {
      await finishIsland(
        t,
        premium: !play,
        purchases: play ? ['nano_bundle_0'] : [],
      );
      expect(popup, findsNothing);
      expect(banner, findsNothing);
    });
  }

  testWidgets(
    'Cosmetic alone keeps ads. Declining preserves progress on return',
    (t) async {
      final journal = await finishIsland(t, purchases: ['nano_cat_2']);
      final before = journal.yarn;
      await tap(t, 'nano_support_skip');
      expect(popup, findsNothing);
      expect(banner, findsOneWidget);
      expect(journal.yarn, before);
      expect(journal.supportOffered, isTrue);
      await tap(t, 'nano_play');
      expect(find.byKey(const ValueKey('nano_board_7')), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(popup, findsNothing);
    },
  );

  testWidgets('No support request on island 2 completion', (t) async {
    final journal = await finishIsland(t, level: 12);
    expect(journal.supportOffered, isFalse);
    expect(popup, findsNothing);
  });
}
