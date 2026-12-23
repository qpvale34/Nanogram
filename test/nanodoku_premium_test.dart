import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/premium.dart';

import 'package:reklam_getirisi_uygulamasi/nanodoku/quests.dart';

void main() {
  test('wing access follows progress and Premium for each profile', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final save = Campaign(prefs);
    final journal = CatJournal(save);
    journal.equipWings(1);
    journal.equipWings(2);
    expect(journal.wings, 1);
    PremiumAccess(save).activate('123456');
    journal.equipWings(5);
    expect(CatJournal(save).wings, 5);
    expect(CatJournal(Campaign.forPlayer(prefs, 'X')).wings, 0);
    PremiumAccess(save).deactivate();
    expect(journal.wings, 0);
    for (var i = 1; i <= 6; i++) {
      journal.record(DateTime(2026, 1, i), flawless: true, unaided: true);
      expect(journal.canEquipWings(3), i >= 3);
      expect(journal.canEquipWings(4), i >= 6);
    }
  });
  test(
    'PremiumAccess activates with dev code, persists per player, and resets',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final saveA = Campaign.forPlayer(prefs, 'alice');
      final saveB = Campaign.forPlayer(prefs, 'bob');

      final accessA = PremiumAccess(saveA);
      final accessB = PremiumAccess(saveB);

      expect(accessA.active, isFalse);
      expect(accessA.themeIndex, 0);
      expect(accessA.hideTimer, isFalse);
      expect(accessA.showTrail, isFalse);

      expect(accessA.activate('000000'), isFalse);
      expect(accessA.active, isFalse);

      expect(accessA.activate('123456'), isTrue);
      expect(accessA.active, isTrue);
      expect(accessB.active, isFalse);

      accessA.setTheme(1);
      accessA.setHideTimer(true);
      accessA.setShowTrail(true);

      expect(accessA.themeIndex, 1);
      expect(accessA.accent, premiumThemes[1].accent);
      expect(accessA.background, premiumThemes[1].background);
      expect(accessA.hideTimer, isTrue);
      expect(accessA.showTrail, isTrue);
      expect(prefs.getBool('nanodoku_premium:${saveA.key}:active'), isTrue);

      accessA.resetToOriginal();
      expect(accessA.themeIndex, 0);
      expect(accessA.hideTimer, isFalse);
      expect(accessA.showTrail, isFalse);

      accessA.deactivate();
      expect(accessA.active, isFalse);
    },
  );

  testWidgets('PremiumPage activates via dev code and selects theme', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final save = Campaign.forPlayer(prefs, 'alice');

    await tester.pumpWidget(MaterialApp(home: PremiumPage(save)));
    await tester.pumpAndSettle();

    final codeField = find.byKey(const ValueKey('nano_premium_code'));
    final activateBtn = find.byKey(const ValueKey('nano_premium_activate'));
    final theme1 = find.byKey(const ValueKey('nano_theme_1'));

    await tester.ensureVisible(codeField);
    await tester.enterText(codeField, 'wrong');
    await tester.tap(activateBtn);
    await tester.pumpAndSettle();
    expect(PremiumAccess(save).active, isFalse);

    await tester.enterText(codeField, '123456');
    await tester.tap(activateBtn);
    await tester.pumpAndSettle();
    expect(PremiumAccess(save).active, isTrue);

    await tester.ensureVisible(theme1);
    await tester.tap(theme1);
    await tester.pumpAndSettle();
    expect(PremiumAccess(save).themeIndex, 1);
  });
}
