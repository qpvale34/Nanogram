import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device-local reward for the test integration. Play purchases will use a
/// separate verified entitlement, never a local flag or a developer password.
class PremiumPass extends ChangeNotifier with WidgetsBindingObserver {
  static const duration = Duration(minutes: 30);
  static const key = 'reward_until_ms';
  final DateTime Function() now;
  PremiumPass({DateTime Function()? clock}) : now = clock ?? DateTime.now {
    WidgetsBinding.instance.addObserver(this);
  }
  Timer? _timer;
  DateTime? _until;
  bool _disposed = false;
  bool ready = false;
  bool _renewalDue = false;
  bool get renewalDue => _renewalDue;
  bool get active => remaining > Duration.zero;
  Duration get remaining => _until?.difference(now()) ?? Duration.zero;

  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final end = prefs.getInt(key);
      if (end != null && !ready) {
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
