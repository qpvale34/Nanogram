import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'reward_cache.dart';

enum RewardResult { earned, skipped, unavailable }

/// The Android build validates the publisher and installs the matching app ID.
class SampleAds {
  static const demo = !kReleaseMode || !bool.hasEnvironment('ADMOB_APP_ID');
  static const bannerId = demo
      ? 'ca-app-pub-3940256099942544/9214589741'
      : String.fromEnvironment('ADMOB_BANNER_ID');
  static const rewardId = demo
      ? 'ca-app-pub-3940256099942544/5224354917'
      : String.fromEnvironment('ADMOB_REWARDED_ID');
  static const _request = AdRequest(nonPersonalizedAds: true);

  static final privacyRequired = ValueNotifier(false);
  static final privacyVersion = ValueNotifier(0);
  static Future<void>? _init;
  static bool _showing = false;
  static final _rewards = RewardCache<RewardedAd>(
    load: _loadReward,
    dispose: (ad) => ad.dispose().ignore(),
    now: DateTime.now,
  );

  static Future<void> initialize() =>
      _init ??= _start().onError((Object e, StackTrace stack) {
        _init = null;
        Error.throwWithStackTrace(e, stack);
      });

  static Future<void> _start() async {
    if (!demo) {
      final info = ConsentInformation.instance;
      final updated = Completer<bool>();
      info.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () => updated.complete(true),
        (_) => updated.complete(false),
      );
      if (await updated.future.timeout(const Duration(seconds: 30))) {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
      }
      privacyRequired.value =
          await info.getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
      if (!await info.canRequestAds()) throw StateError('Ads unavailable');
    }
    await MobileAds.instance.initialize().timeout(const Duration(seconds: 32));
  }

  static Future<bool> privacyOptions() async {
    var success = false;
    try {
      await ConsentForm.showPrivacyOptionsForm(
        (error) => success = error == null,
      );
      if (success) {
        clearReward();
        _init = null;
        privacyVersion.value++;
      }
    } catch (_) {
      return false;
    }
    return success;
  }

  static Future<bool> preload() => _rewards.preload();
  static void clearReward() => _rewards.clear();

  static Future<RewardedAd?> _loadReward() async {
    await initialize();
    final loaded = Completer<RewardedAd?>();
    await RewardedAd.load(
      adUnitId: rewardId,
      request: _request,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (loaded.isCompleted) {
            ad.dispose().ignore();
          } else {
            if (kDebugMode) debugPrint('AdMob rewarded loaded');
            loaded.complete(ad);
          }
        },
        onAdFailedToLoad: (error) {
          if (kDebugMode) debugPrint('AdMob rewarded failed: $error');
          if (!loaded.isCompleted) loaded.complete(null);
        },
      ),
    );
    final timer = Timer(const Duration(seconds: 20), () {
      if (!loaded.isCompleted) loaded.complete(null);
    });
    try {
      return await loaded.future;
    } finally {
      timer.cancel();
    }
  }

  static Future<RewardResult> watch() async {
    if (_showing) return RewardResult.unavailable;
    _showing = true;
    try {
      // Time out the wait, never start a fullscreen ad after the user has left.
      if (!await preload().timeout(
        const Duration(seconds: 20),
        onTimeout: () => false,
      )) {
        return RewardResult.unavailable;
      }
      final ad = await _rewards.take();
      if (ad == null) return RewardResult.unavailable;
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        await ad.dispose();
        return RewardResult.unavailable;
      }
      final dismissed = Completer<RewardResult>();
      var earned = false;
      void finish(RewardResult result) {
        if (!dismissed.isCompleted) dismissed.complete(result);
      }

      try {
        ad.fullScreenContentCallback = FullScreenContentCallback(
          onAdDismissedFullScreenContent: (_) =>
              finish(earned ? RewardResult.earned : RewardResult.skipped),
          onAdFailedToShowFullScreenContent: (_, _) =>
              finish(RewardResult.unavailable),
        );
        await ad.show(onUserEarnedReward: (_, _) => earned = true);
        return await dismissed.future.timeout(
          const Duration(minutes: 5),
          onTimeout: () => RewardResult.unavailable,
        );
      } finally {
        await ad.dispose().catchError((Object _) {});
      }
    } catch (_) {
      return RewardResult.unavailable;
    } finally {
      _showing = false;
    }
  }
}

class SampleBanner extends StatelessWidget {
  const SampleBanner({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: SampleAds.privacyVersion,
    builder: (_, version, _) => LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth.floor();
        if (width < 320) return const SizedBox.shrink();
        return _BannerSlot(key: ValueKey((width, version)), width: width);
      },
    ),
  );
}

class _BannerSlot extends StatefulWidget {
  const _BannerSlot({super.key, required this.width});
  final int width;
  @override
  State<_BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends State<_BannerSlot> {
  BannerAd? _ad;
  Timer? _retry;
  int _failures = 0;
  bool _ready = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await SampleAds.initialize();
      if (!mounted) return;
      SampleAds.preload().ignore();
      final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(
        widget.width,
      );
      if (!mounted) return;
      // Keep a compact slot on phones with little vertical space.
      final useAdaptive =
          size != null &&
          size.width <= widget.width &&
          size.height > 0 &&
          size.height <= MediaQuery.sizeOf(context).height * .12;
      final ad = BannerAd(
        size: useAdaptive ? size : AdSize.banner,
        adUnitId: SampleAds.bannerId,
        request: SampleAds._request,
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (!mounted || ad != _ad) return;
            _failures = 0;
            if (kDebugMode) debugPrint('AdMob banner loaded');
            setState(() => _ready = true);
          },
          onAdFailedToLoad: (ad, error) {
            if (kDebugMode) debugPrint('AdMob banner failed: $error');
            if (ad == _ad) _fail();
          },
        ),
      );
      _ad = ad;
      await ad.load();
    } catch (_) {
      _fail();
    }
  }

  void _release() {
    final old = _ad;
    _ad = null;
    old?.dispose().ignore();
  }

  void _fail() {
    if (!mounted || _retry != null) return;
    _release();
    if (_ready) setState(() => _ready = false);
    const delays = [30, 60, 120];
    if (_failures >= delays.length) return;
    _retry = Timer(Duration(seconds: delays[_failures++]), () {
      _retry = null;
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _retry?.cancel();
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_ready || ad == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
