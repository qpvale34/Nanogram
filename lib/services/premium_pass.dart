import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Only a verified, acknowledged non-consumable entitlement may return true.
/// No store is installed until Play Billing is configured.
abstract interface class PremiumStore {
  Future<bool> purchaseVerified();
  Future<bool> restoreVerified();
}

class PremiumPass extends ChangeNotifier with WidgetsBindingObserver {
  static const duration = Duration(minutes: 30);
  static const key = 'reward_until_ms';
  final DateTime Function() now;
  PremiumPass({DateTime Function()? clock, this.store})
    : now = clock ?? DateTime.now {
    WidgetsBinding.instance.addObserver(this);
  }
  Timer? _timer;
  DateTime? _until;
  bool _disposed = false;
  bool ready = false;
  bool _renewalDue = false;
  bool get renewalDue => _renewalDue;
  final PremiumStore? store;
  bool _permanent = false;
  bool _bundle = false;
  bool get permanent => _permanent || _bundle;

  void syncBundle(bool owned) {
    if (_disposed || _bundle == owned) return;
    _bundle = owned;
    if (owned) {
      _until = null;
      _renewalDue = false;
    }
    _refresh();
  }

  bool get active => permanent || remaining > Duration.zero;
  Duration get remaining => _until?.difference(now()) ?? Duration.zero;

  void _activatePurchase() {
    _permanent = true;
    _until = null;
    _renewalDue = false;
    _refresh();
  }

  Future<bool> purchase() async {
    if (store == null || permanent || _disposed) return false;
    final verified = await store!.purchaseVerified();
    if (!verified || _disposed || permanent) return false;
    _activatePurchase();
    return true;
  }

  Future<void> restore() async {
    if (store != null) {
      try {
        if (await store!.restoreVerified()) {
          if (!_disposed) _activatePurchase();
          return;
        }
      } catch (_) {
        // Store unavailable. Still honor the independent ad reward.
      }
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final end = prefs.getInt(key);
      if (end != null && !ready && !permanent) {
        _until = DateTime.fromMillisecondsSinceEpoch(end);
      }
    } catch (_) {
      // Storage unavailable: stay on the free tier.
    }
    _refresh();
  }

  Future<void> grantReward() async {
    final end = now().add(duration);
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setInt(key, end.millisecondsSinceEpoch)) {
      throw StateError('Reward could not be saved');
    }
    _until = end;
    _renewalDue = false;
    _refresh();
  }

  Future<void> declineRenewal() async {
    if (!_renewalDue) return;
    _renewalDue = false;
    _refresh();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!active) await prefs.remove(key);
    } catch (_) {
      // A stale timestamp cannot grant access, even if storage is unavailable.
    }
  }

  void _refresh() {
    if (_disposed) return;
    ready = true;
    _timer?.cancel();
    final left = remaining;
    if (left > Duration.zero && left <= duration) {
      _timer = Timer(left, _refresh);
    } else {
      if (_until != null && left <= Duration.zero) _renewalDue = true;
      _until = null;
    }
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && ready) _refresh();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
