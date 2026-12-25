import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

enum RewardResult { earned, skipped, unavailable }

/// Android AdMob demo units only. No live ad requests.
class SampleAds {
  static const _banner = 'ca-app-pub-3940256099942544/6300978111';
  static const _reward = 'ca-app-pub-3940256099942544/5224354917';
  static Future<InitializationStatus>? _init;
  static Future<void> initialize() async {
    try {
      await (_init ??= MobileAds.instance.initialize()).timeout(
        const Duration(seconds: 32),
      );
    } catch (_) {
      _init = null;
      rethrow;
    }
  }

  static bool _showing = false;

  static Future<RewardResult> watch() async {
    if (_showing) return RewardResult.unavailable;
    _showing = true;
    try {
      return await _playTestVideo();
    } finally {
      _showing = false;
    }
  }

  static Future<RewardResult> _playTestVideo() async {
    final loaded = Completer<RewardedAd?>();
    final timeout = Timer(
      const Duration(seconds: 20),
      () => loaded.complete(null),
    );
    try {
      unawaited(
        initialize()
            .then((_) async {
              if (loaded.isCompleted) return;
              await RewardedAd.load(
                adUnitId: _reward,
                request: const AdRequest(nonPersonalizedAds: true),
                rewardedAdLoadCallback: RewardedAdLoadCallback(
                  onAdLoaded: (ad) {
                    if (loaded.isCompleted) {
                      ad.dispose();
                    } else {
                      loaded.complete(ad);
                    }
                  },
                  onAdFailedToLoad: (_) {
                    if (!loaded.isCompleted) loaded.complete(null);
                  },
                ),
              );
            })
            .catchError((Object _) {
              if (!loaded.isCompleted) loaded.complete(null);
            }),
      );
      final ad = await loaded.future;
      timeout.cancel();
      if (ad == null) return RewardResult.unavailable;
      final dismissed = Completer<RewardResult>();
      var earned = false;
      void finish(RewardResult result) {
        if (!dismissed.isCompleted) dismissed.complete(result);
      }
      try {
        ad.fullScreenContentCallback = FullScreenContentCallback(
          onAdDismissedFullScreenContent: (_) => finish(
            earned ? RewardResult.earned : RewardResult.skipped,
          ),
          onAdFailedToShowFullScreenContent: (_, _) =>
              finish(RewardResult.unavailable),
        );
        await ad.show(onUserEarnedReward: (_, _) => earned = true);
        return await dismissed.future.timeout(
          const Duration(minutes: 5),
          onTimeout: () => RewardResult.unavailable,
        );
      } finally {
        await ad.dispose();
      }
    } catch (_) {
      return RewardResult.unavailable;
    } finally {
      timeout.cancel();
    }
  }
}

class SampleBanner extends StatefulWidget {
  const SampleBanner({super.key});
  @override
  State<SampleBanner> createState() => _SampleBannerState();
}

class _SampleBannerState extends State<SampleBanner> {
  BannerAd? _ad;
  bool _ready = false;
  bool _failed = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await SampleAds.initialize();
      if (!mounted) return;
      final ad = BannerAd(
        size: AdSize.banner,
        adUnitId: SampleAds._banner,
        request: const AdRequest(nonPersonalizedAds: true),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _ready = true);
          },
          onAdFailedToLoad: (_, _) => _fail(),
        ),
      );
      _ad = ad;
      await ad.load();
    } catch (_) {
      _fail();
    }
  }

  void _fail() {
    _ad?.dispose();
    _ad = null;
    if (mounted) setState(() => _failed = true);
  }

  @override
  void dispose() {
    _ad?.dispose();
    _ad = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _failed
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: 320,
            height: 50,
            child: _ready ? AdWidget(ad: _ad!) : null,
          ),
        );
}
