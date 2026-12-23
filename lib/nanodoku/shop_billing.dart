import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'premium_access.dart';
import 'shop_catalog.dart';

/// Only a successful, signature-checked inventory replaces cached Play rights.
/// Play rights belong to the store account. Test rights are local to a profile.
class ShopBilling extends ChangeNotifier {
  ShopBilling._() {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'updated') return;
      final result = call.arguments as String;
      if (result == 'ok' || result == 'owned') {
        await refresh();
      } else {
        status = result;
        notifyListeners();
      }
    });
  }
  static final instance = ShopBilling._();
  static const _channel = MethodChannel('com.nanodoku.app/shop');
  Map<String, String> prices = {};
  Set<String> pending = {};
  String status = 'idle';
  bool busy = false;
  bool _again = false;
  static const _limit = Duration(seconds: 20);

  Future<void> refresh({bool loadPrices = false}) async {
    if (busy) {
      _again = true;
      return;
    }
    busy = true;
    status = 'loading';
    notifyListeners();
    try {
      final args = {'ids': shopIds.toList()};
      final inventory = await _channel
          .invokeMapMethod<String, dynamic>('restore', args)
          .timeout(_limit);
      if (inventory == null) throw const FormatException();
      final owned = (inventory['owned'] as List)
          .cast<String>()
          .where(shopIds.contains)
          .toList();
      pending = (inventory['pending'] as List)
          .cast<String>()
          .where(shopIds.contains)
          .toSet();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(PremiumAccess.playKey, owned);
      if (loadPrices) {
        prices =
            await _channel
                .invokeMapMethod<String, String>('prices', args)
                .timeout(_limit) ??
            {};
      }
      status = pending.isEmpty ? 'ready' : 'pending';
    } on MissingPluginException {
      status = 'not_configured';
      prices = {};
    } on PlatformException catch (e) {
      prices = {};
      status = e.code;
    } catch (_) {
      prices = {};
      status = 'offline';
    } finally {
      _finish();
    }
  }

  Future<void> purchase(ShopItem item, String price) async {
    if (busy ||
        !shopIds.contains(item.id) ||
        pending.contains(item.id) ||
        prices[item.id] != price) {
      return;
    }
    busy = true;
    status = 'loading';
    notifyListeners();
    try {
      final result = await _channel
          .invokeMethod<String>('buy', {
            'ids': [item.id],
            'price': price,
          })
          .timeout(_limit);
      if (result == 'owned') _again = true;
      status = result == 'ok' ? 'checkout' : result ?? 'error';
    } catch (_) {
      status = 'unavailable';
      prices = {};
    } finally {
      _finish();
    }
  }

  void _finish() {
    busy = false;
    notifyListeners();
    if (_again) {
      _again = false;
      unawaited(refresh(loadPrices: true));
    }
  }
}
