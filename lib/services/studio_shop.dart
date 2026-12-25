import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum StudioKind { scene, bench, clock, bundle }

enum Studio {
  classic,
  aurora,
  sunset,
  cosmos,
  reef,
  forest,
  volcano,
  benchStandard,
  benchCarbon,
  benchCopper,
  benchJade,
  clockStandard,
  clockNeon,
  clockGold,
  clockIce,
  bundle;

  StudioKind get kind => switch (this) {
    benchStandard ||
    benchCarbon ||
    benchCopper ||
    benchJade => StudioKind.bench,
    clockStandard || clockNeon || clockGold || clockIce => StudioKind.clock,
    bundle => StudioKind.bundle,
    _ => StudioKind.scene,
  };
  bool get free =>
      this == classic || this == benchStandard || this == clockStandard;
  String get id => switch (this) {
    bundle => 'premium_unlock',
    benchCarbon => 'bench_carbon',
    benchCopper => 'bench_copper',
    benchJade => 'bench_jade',
    clockNeon => 'clock_neon',
    clockGold => 'clock_gold',
    clockIce => 'clock_ice',
    _ => 'studio_$name',
  };
  String get preference =>
      kind == StudioKind.scene ? 'selected_studio' : 'selected_${kind.name}';
}

/// Play owns the entitlement. Only the user's choice is saved locally.
class StudioShop extends ChangeNotifier with WidgetsBindingObserver {
  StudioShop() {
    WidgetsBinding.instance.addObserver(this);
    channel.setMethodCallHandler(_onPurchase);
  }
  static const channel = MethodChannel('com.nanogram3d.app/shop');
  static const _limit = Duration(seconds: 18);
  static final _products = Studio.values
      .where((item) => !item.free)
      .map((s) => s.id)
      .toList();
  Set<String> _owned = {}, _pending = {};
  Map<String, String> _prices = {};
  final _selected = <StudioKind, Studio>{};
  Studio get selected => _selected[StudioKind.scene] ?? Studio.classic;
  Studio get clock => _selected[StudioKind.clock] ?? Studio.clockStandard;
  Studio get bench => _selected[StudioKind.bench] ?? Studio.benchStandard;
  bool isSelected(Studio item) =>
      item == selected || item == clock || item == bench;
  bool get hasBundle => _owned.contains(Studio.bundle.id);
  bool blocked(Studio item) =>
      pending(item) ||
      pending(Studio.bundle) ||
      (item == Studio.bundle && _pending.isNotEmpty);
  int get remaining =>
      Studio.values.where((x) => x != Studio.bundle && !owns(x)).length;

  Studio? _requested, purchased;
  String status = 'idle';
  bool _running = false, _again = false, _closed = false;
  bool _withPrices = false;
  Timer? _fallback;
  Timer? _deadline;

  // The billing channel is serialized. Cancel its timeout on app teardown,
  // including when a detached engine no longer replies.
  Future<T> _bounded<T>(Future<T> request) async {
    final timeout = Completer<T>();
    _deadline = Timer(
      _limit,
      () => timeout.completeError(TimeoutException('Play Billing')),
    );
    try {
      return await Future.any([request, timeout.future]);
    } finally {
      _deadline?.cancel();
    }
  }

  bool get busy => _running || status == 'checkout';
  bool owns(Studio studio) =>
      studio.free || hasBundle || _owned.contains(studio.id);
  bool pending(Studio studio) => _pending.contains(studio.id);
  String? price(Studio studio) => _prices[studio.id];

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refresh());
    }
  }

  Future<void> _onPurchase(MethodCall call) async {
    if (_closed || call.method != 'updated') return;
    _fallback?.cancel();
    final result = call.arguments;
    if (result == 'ok' || result == 'owned') {
      await refresh();
    } else {
      _requested = null;
      status = result == 'cancelled' ? 'cancelled' : 'error';
      notifyListeners();
    }
  }

  Future<void> refresh({bool prices = false}) async {
    if (_closed) return;
    _withPrices |= prices;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    status = 'loading';
    notifyListeners();
    final fetch = _withPrices;
    _withPrices = false;
    try {
      final args = {'ids': _products};
      final items = await _bounded(
        channel.invokeMapMethod<String, dynamic>('restore', args),
      );
      if (items == null) throw const FormatException();
      final owned = (items['owned'] as List)
          .cast<String>()
          .where(_products.contains)
          .toSet();
      final pendingIds = (items['pending'] as List)
          .cast<String>()
          .where(_products.contains)
          .toSet();
      final prefs = await SharedPreferences.getInstance();
      if (_closed) return;
      _owned = owned;
      _pending = pendingIds;
      _selected.clear();
      for (final item in Studio.values) {
        if (item != Studio.bundle &&
            owns(item) &&
            prefs.getString(item.preference) == item.id) {
          _selected[item.kind] = item;
        }
      }
      final requested = _requested;
      if (requested != null && _owned.contains(requested.id)) {
        purchased = requested;
        _requested = null;
        _fallback?.cancel();
      }
      if (fetch) {
        _prices =
            await _bounded(
              channel.invokeMapMethod<String, String>('prices', args),
            ) ??
            {};
      }
      status = _pending.isNotEmpty ? 'pending' : 'ready';
    } on MissingPluginException {
      _fail('not_configured');
    } on PlatformException catch (e) {
      _fail(e.code);
    } catch (_) {
      _fail('offline');
    } finally {
      _finish();
    }
  }

  Future<void> buy(Studio studio, String displayedPrice) async {
    if (_closed ||
        busy ||
        owns(studio) ||
        blocked(studio) ||
        displayedPrice.isEmpty ||
        price(studio) != displayedPrice) {
      return;
    }
    _running = true;
    _requested = studio;
    status = 'loading';
    notifyListeners();
    try {
      final result = await _bounded(
        channel.invokeMethod<String>('buy', {
          'ids': [studio.id],
          'price': displayedPrice,
        }),
      );
      if (_closed || _requested == null) return;
      if (result == 'ok') {
        status = 'checkout';
        _fallback?.cancel();
        _fallback = Timer(
          const Duration(minutes: 2),
          () => unawaited(refresh()),
        );
      } else if (result == 'owned') {
        _again = true;
      } else {
        _requested = null;
        status = result ?? 'error';
      }
    } catch (_) {
      _requested = null;
      _fail('unavailable');
    } finally {
      _finish();
    }
  }

  void _fail(String reason) {
    status = reason;
    _prices = {};
  }

  void _finish() {
    _running = false;
    if (_closed) return;
    notifyListeners();
    if (_again) {
      _again = false;
      unawaited(refresh());
    }
  }

  Future<void> select(Studio studio) async {
    if (_closed || !owns(studio) || studio == Studio.bundle) return;
    final prefs = await SharedPreferences.getInstance();
    if (_closed || !owns(studio) || studio == Studio.bundle) return;
    _selected[studio.kind] = studio;
    notifyListeners();
    await prefs.setString(studio.preference, studio.id);
  }

  @override
  void dispose() {
    _closed = true;
    _deadline?.cancel();
    _fallback?.cancel();
    channel.setMethodCallHandler(null);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

class StudioScope extends InheritedNotifier<StudioShop> {
  const StudioScope({super.key, required StudioShop shop, required super.child})
    : super(notifier: shop);
  static Studio current(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<StudioScope>()
          ?.notifier
          ?.selected ??
      Studio.classic;
  static Studio bench(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<StudioScope>()
          ?.notifier
          ?.bench ??
      Studio.benchStandard;
  static Studio clock(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<StudioScope>()
          ?.notifier
          ?.clock ??
      Studio.clockStandard;
  static StudioShop read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StudioScope>()!.notifier!;
}
