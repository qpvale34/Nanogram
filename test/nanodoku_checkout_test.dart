import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/premium.dart';

void main() {
  testWidgets('Shop test purchase equips a single cat and can be reset', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final save = Campaign(await SharedPreferences.getInstance());
    await tester.pumpWidget(MaterialApp(home: PremiumPage(save)));
    await tester.pumpAndSettle();
    Future<void> tap(String id) async {
      final target = find.byKey(ValueKey(id));
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('nano_cat_1');
    await tap('shop_test_buy');
    final access = PremiumAccess(save);
    expect(access.has('nano_cat_1'), isTrue);
    expect(access.has('nano_cat_2'), isFalse);
    expect(access.active, isFalse);
    await tap('shop_reset_tests');
    expect(access.has('nano_cat_1'), isFalse);
    expect(save.unlocked, 1);
  });
}
