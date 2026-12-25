import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Only a verified, acknowledged non-consumable entitlement may return true.
/// No store is installed until Play Billing is configured.
abstract interface class PremiumStore {
  Future<bool> purchaseVerified();
  Future<bool> restoreVerified();
}

class PremiumPass extends ChangeNotifier {
  PremiumPass({this.store});
  static const key = 'reward_until_ms'; // Legacy timestamps never grant access.
  final PremiumStore? store;
  bool ready = false;
  bool _disposed = false;
  bool _verified = false;
  bool _bundle = false;
  bool get permanent => _verified || _bundle;
  bool get active => permanent;

  void syncBundle(bool owned) {
    if (_disposed || _bundle == owned) return;
    _bundle = owned;
    notifyListeners();
  }

  Future<bool> purchase() async {
    if (store == null || active || _disposed) return false;
    if (!await store!.purchaseVerified() || _disposed) return false;
    _verified = true;
    notifyListeners();
    return true;
  }

  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(key)) await prefs.remove(key);
    } catch (_) {
      // Ignore stale timestamps even when storage is inaccessible.
    }
    try {
      if (store != null && await store!.restoreVerified()) _verified = true;
    } catch (_) {
      // Offline. Never fabricate a purchase.
    }
    if (!_disposed) {
      ready = true;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
