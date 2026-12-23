import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';

import 'package:reklam_getirisi_uygulamasi/nanodoku/premium_access.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/shop_catalog.dart';

void main() {
  test('shop catalog has unique IDs, valid prices, and matching shopIds', () {
    final ids = shopItems.map((item) => item.id).toList();
    expect(ids.toSet().length, ids.length);

    for (final item in shopItems) {
      expect(item.lira, greaterThanOrEqualTo(0));
      expect(item.paid, item.lira > 0);
    }

    expect(bundle.id, 'nano_bundle_0');
    expect(bundle.paid, isTrue);
    expect(
      shopIds,
      shopItems.where((item) => item.paid).map((item) => item.id).toSet(),
    );
    expect(shopIds.contains(bundle.id), isTrue);
  });

  test('free items are owned by default and paid items start locked', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final save = Campaign.forPlayer(prefs, 'alice');

    for (final item in shopItems) {
      if (!item.paid) {
        expect(item.owned(save), isTrue, reason: '${item.id} should be free');
      } else {
        expect(
          item.owned(save),
          isFalse,
          reason: '${item.id} should start locked',
        );
      }
    }
  });

  test('ShopItem.toggle only works when owned and toggles selection', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final save = Campaign.forPlayer(prefs, 'alice');

    final lockedMask = shopItems.firstWhere((i) => i.id == 'nano_mask_1');
    expect(lockedMask.owned(save), isFalse);
    lockedMask.toggle(save);
    expect(lockedMask.selected(save), isFalse);

    final freeEarring = shopItems.firstWhere((i) => i.id == 'nano_earring_1');
    expect(freeEarring.owned(save), isTrue);
    expect(freeEarring.selected(save), isFalse);
    freeEarring.toggle(save);
    expect(freeEarring.selected(save), isTrue);
    freeEarring.toggle(save);
    expect(freeEarring.selected(save), isFalse);

    await PremiumAccess(save).simulate(lockedMask.id);
    expect(lockedMask.owned(save), isTrue);
    lockedMask.toggle(save);
    expect(lockedMask.selected(save), isTrue);
    lockedMask.toggle(save);
    expect(lockedMask.selected(save), isFalse);

    bundle.toggle(save);
    expect(bundle.selected(save), isFalse);
  });

  test(
    'simulate unlocks per player, persists, and rejects duplicates',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final saveA = Campaign.forPlayer(prefs, 'alice');
      final saveB = Campaign.forPlayer(prefs, 'bob');

      final accessA = PremiumAccess(saveA);
      final accessB = PremiumAccess(saveB);

      expect(await accessA.simulate('nano_mask_1'), isTrue);
      expect(await accessA.simulate('nano_mask_1'), isFalse);

      expect(PremiumAccess(saveA).ownsMask(1), isTrue);
      expect(accessB.ownsMask(1), isFalse);
    },
  );

  test('purchasing a cat does not advance campaign progress', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final save = Campaign.forPlayer(prefs, 'alice');

    expect(save.unlocked, 1);
    expect(await PremiumAccess(save).simulate('nano_cat_1'), isTrue);
    expect(save.unlocked, 1);
    expect(
      shopItems.firstWhere((i) => i.id == 'nano_cat_1').owned(save),
      isTrue,
    );
  });

  test('full bundle unlocks all items including cats and wings', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final save = Campaign.forPlayer(prefs, 'alice');
    final access = PremiumAccess(save);

    expect(await access.simulate(bundle.id), isTrue);
    expect(access.active, isTrue);
    expect(await access.simulate('nano_mask_2'), isFalse);

    for (final item in shopItems) {
      expect(
        item.owned(save),
        isTrue,
        reason: '${item.id} should be owned with bundle',
      );
    }
  });

  test('Play entitlements are shared across profiles, survive resetTests, and relock on refund', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final saveA = Campaign.forPlayer(prefs, 'alice');
    final saveB = Campaign.forPlayer(prefs, 'bob');

    await prefs.setStringList(PremiumAccess.playKey, ['nano_skin_2']);
    expect(PremiumAccess(saveA).ownsSkin(2), isTrue);
    expect(PremiumAccess(saveB).ownsSkin(2), isTrue);

    await PremiumAccess(saveA).simulate('nano_mask_1');
    expect(PremiumAccess(saveA).ownsMask(1), isTrue);

    PremiumAccess(saveA).resetTests();
    expect(PremiumAccess(saveA).ownsMask(1), isFalse);
    expect(PremiumAccess(saveA).ownsSkin(2), isTrue);

    PremiumAccess(saveA).setSkin(2);
    expect(PremiumAccess(saveA).skin, 2);

    // Refund relocks the item and falls back to default selection.
    await prefs.setStringList(PremiumAccess.playKey, []);
    expect(PremiumAccess(saveA).ownsSkin(2), isFalse);
    expect(PremiumAccess(saveB).ownsSkin(2), isFalse);
    expect(PremiumAccess(saveA).skin, 0);
  });
}
