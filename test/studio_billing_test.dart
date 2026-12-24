import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/services/studio_shop.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = StudioShop.channel;

  void setMockChannel(
    Future<dynamic>? Function(MethodCall call)? handler,
  ) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
  }

  tearDown(() {
    setMockChannel(null);
  });

  testWidgets('missing config sets not_configured status', (tester) async {
    SharedPreferences.setMockInitialValues({});
    setMockChannel((call) async {
      throw MissingPluginException();
    });

    final shop = StudioShop();
    addTearDown(shop.dispose);

    await shop.refresh(prices: true);

    expect(shop.status, 'not_configured');
    expect(shop.owns(Studio.classic), isTrue);
    expect(shop.owns(Studio.aurora), isFalse);
    expect(shop.price(Studio.aurora), isNull);
  });

  testWidgets('restore and select persistence across instances', (tester) async {
    SharedPreferences.setMockInitialValues({});
    setMockChannel((call) async {
      if (call.method == 'restore') {
        return {
          'owned': ['studio_aurora'],
          'pending': <String>[],
        };
      }
      return null;
    });

    final shop1 = StudioShop();
    await shop1.refresh();
    expect(shop1.owns(Studio.aurora), isTrue);
    expect(shop1.selected, Studio.classic);

    await shop1.select(Studio.aurora);
    expect(shop1.selected, Studio.aurora);
    shop1.dispose();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('selected_studio'), 'studio_aurora');

    final shop2 = StudioShop();
    addTearDown(shop2.dispose);
    await shop2.refresh();
    expect(shop2.selected, Studio.aurora);
  });

  testWidgets('revocation falls back to classic', (tester) async {
    SharedPreferences.setMockInitialValues({'selected_studio': 'studio_aurora'});
    setMockChannel((call) async {
      if (call.method == 'restore') {
        return {
          'owned': <String>[],
          'pending': <String>[],
        };
      }
      return null;
    });

    final shop = StudioShop();
    addTearDown(shop.dispose);

    await shop.refresh();

    expect(shop.owns(Studio.aurora), isFalse);
    expect(shop.selected, Studio.classic);
  });

  testWidgets('pending or changed price cannot buy', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var buyCalls = 0;
    setMockChannel((call) async {
      if (call.method == 'restore') {
        return {
          'owned': <String>[],
          'pending': ['studio_aurora'],
        };
      }
      if (call.method == 'prices') {
        return {
          'studio_aurora': r'$1.99',
          'studio_sunset': r'$2.99',
        };
      }
      if (call.method == 'buy') {
        buyCalls++;
        return 'ok';
      }
      return null;
    });

    final shop = StudioShop();
    addTearDown(shop.dispose);

    await shop.refresh(prices: true);
    expect(shop.status, 'pending');
    expect(shop.pending(Studio.aurora), isTrue);

    await shop.buy(Studio.aurora, r'$1.99');
    await shop.buy(Studio.sunset, r'$9.99');
    await shop.buy(Studio.sunset, '');

    expect(buyCalls, 0);
  });

  testWidgets('cancelled purchase does not unlock', (tester) async {
    SharedPreferences.setMockInitialValues({});
    setMockChannel((call) async {
      if (call.method == 'restore') {
        return {
          'owned': <String>[],
          'pending': <String>[],
        };
      }
      if (call.method == 'prices') {
        return {'studio_aurora': r'$1.99'};
      }
      if (call.method == 'buy') {
        return 'ok';
      }
      return null;
    });

    final shop = StudioShop();
    addTearDown(shop.dispose);

    await shop.refresh(prices: true);
    await shop.buy(Studio.aurora, r'$1.99');
    expect(shop.status, 'checkout');
    expect(shop.owns(Studio.aurora), isFalse);

    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(const MethodCall('updated', 'cancelled')),
      (_) {},
    );
    await tester.pump();

    expect(shop.status, 'cancelled');
    expect(shop.owns(Studio.aurora), isFalse);
    expect(shop.purchased, isNull);
  });

  testWidgets('checkout granted only after verified owned inventory via refresh', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var owned = <String>[];
    setMockChannel((call) async {
      if (call.method == 'restore') {
        return {
          'owned': owned,
          'pending': <String>[],
        };
      }
      if (call.method == 'prices') {
        return {'studio_aurora': r'$1.99'};
      }
      if (call.method == 'buy') {
        return 'ok';
      }
      return null;
    });

    final shop = StudioShop();
    addTearDown(shop.dispose);

    await shop.refresh(prices: true);
    await shop.buy(Studio.aurora, r'$1.99');

    expect(shop.status, 'checkout');
    expect(shop.owns(Studio.aurora), isFalse);
    expect(shop.purchased, isNull);

    owned = ['studio_aurora'];
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(const MethodCall('updated', 'ok')),
      (_) {},
    );
    await tester.pump();

    expect(shop.status, 'ready');
    expect(shop.owns(Studio.aurora), isTrue);
    expect(shop.purchased, Studio.aurora);
  });

  testWidgets('unrelated premium state and inventory remain untouched', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'premium_unlocked': true,
    });
    setMockChannel((call) async {
      if (call.method == 'restore') {
        return {
          'owned': ['premium_unlock'],
          'pending': ['premium_other'],
        };
      }
      return null;
    });

    final shop = StudioShop();
    addTearDown(shop.dispose);

    await shop.refresh();

    expect(shop.status, 'ready');
    expect(shop.owns(Studio.aurora), isFalse);
    expect(shop.pending(Studio.aurora), isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('premium_unlocked'), isTrue);
  });
}
