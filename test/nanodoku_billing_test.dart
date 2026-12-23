import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/shop_billing.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/shop_catalog.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/premium_access.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Play bridge blocks pending, rejects changed prices, syncs and revokes only verified ownership', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = ShopBilling.forChannelTest();
    const channel = MethodChannel('com.nanodoku.app/shop');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final product = shopItems.firstWhere((item) => item.id == 'nano_mask_3');
    var stage = 'pending';
    var launches = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'restore':
          if (stage == 'error') throw PlatformException(code: 'offline');
          return {
            'owned': [if (stage == 'paid') product.id, 'invalid'],
            'pending': [if (stage == 'pending') product.id],
          };
        case 'prices':
          return {product.id: '₺29,00'};
        case 'buy':
          launches++;
          return 'cancelled';
        default:
          throw MissingPluginException();
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await store.refresh(loadPrices: true);
    expect(store.pending, contains(product.id));
    expect(prefs.getStringList(PremiumAccess.playKey), isEmpty);
    await store.purchase(product, '₺29,00');
    expect(launches, 0);
    stage = 'cancelled';
    await store.refresh();
    await store.purchase(product, '₺15,00');
    expect(launches, 0);
    await store.purchase(product, '₺29,00');
    expect(launches, 1);
    expect(store.status, 'cancelled');
    stage = 'paid';
    await store.refresh();
    expect(prefs.getStringList(PremiumAccess.playKey), [product.id]);
    stage = 'error';
    await store.refresh();
    expect(prefs.getStringList(PremiumAccess.playKey), [product.id]);
    stage = 'refunded';
    await store.refresh();
    expect(prefs.getStringList(PremiumAccess.playKey), isEmpty);
  });
}
