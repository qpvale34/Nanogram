import 'services/studio_shop.dart';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'services/premium_pass.dart';
import 'services/sample_ads.dart';
import 'services/score_trash.dart';

import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_shell.dart';
import 'settings/game_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  runApp(
    Nanogram3DApp(showAds: android, watchAd: android ? SampleAds.watch : null),
  );
}

class Nanogram3DApp extends StatefulWidget {
  const Nanogram3DApp({
    super.key,
    this.showAds = false,
    this.watchAd,
    this.store,
  });
  final PremiumStore? store;
  final bool showAds;
  final Future<RewardResult> Function()? watchAd;
  @override
  State<Nanogram3DApp> createState() => _Nanogram3DAppState();
}

class _Nanogram3DAppState extends State<Nanogram3DApp> {
  // Stay silent until the saved menu volume is known.
  final _controller = GameSettingsController(
    const GameSettings(menuMusicVolume: 0),
  );
  final _shop = StudioShop();
  late final _pass = PremiumPass(store: widget.store);
  @override
  void initState() {
    super.initState();
    _controller.load();
    _shop.addListener(_syncShop);
    _shop.refresh();
    if (widget.showAds) _pass.addListener(_syncAds);
    _pass.restore();
    ScoreTrash.list().ignore();
  }

  void _syncAds() {
    if (_pass.active) SampleAds.clearReward();
  }

  void _syncShop() => _pass.syncBundle(_shop.hasBundle);

  @override
  void dispose() {
    _shop.removeListener(_syncShop);
    _shop.dispose();
    _controller.dispose();
    if (widget.showAds) {
      _pass.removeListener(_syncAds);
      SampleAds.clearReward();
    }
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StudioScope(
    shop: _shop,
    child: GameSettingsScope(
      controller: _controller,
      child: ValueListenableBuilder<GameSettings>(
        valueListenable: _controller,
        builder: (context, settings, _) => MaterialApp(
          locale: Locale(settings.english ? 'en' : 'tr'),
          supportedLocales: const [Locale('tr'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                disableAnimations:
                    media.disableAnimations || settings.reducedMotion,
              ),
              child: ListenableBuilder(
                listenable: _pass,
                child: child!,
                builder: (context, navigator) {
                  final show =
                      widget.showAds &&
                      _pass.ready &&
                      !_pass.active &&
                      !_pass.renewalDue &&
                      media.size.width - media.padding.horizontal >= 320 &&
                      media.size.height - media.padding.vertical >= 580 &&
                      media.viewInsets.bottom == 0;
                  return ColoredBox(
                    color: const Color(0xff07111e),
                    child: Column(
                      children: [
                        if (show)
                          const SafeArea(bottom: false, child: SampleBanner()),
                        Expanded(
                          key: const ValueKey('routes'),
                          child: MediaQuery.removePadding(
                            context: context,
                            removeTop: show,
                            child: navigator!,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
          title: 'Nanogram 3D',
          debugShowCheckedModeBanner: false,
          themeMode: ThemeMode.dark,
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF0E1017),
            colorScheme: ColorScheme.fromSeed(
              seedColor: settings.accent.color,
              brightness: Brightness.dark,
              surface: const Color(0xFF141720),
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF0E1017),
              elevation: 0,
            ),
            navigationBarTheme: const NavigationBarThemeData(
              backgroundColor: Color(0xFF141720),
              indicatorColor: Color(0x28D4AF37),
            ),
          ),
          home: HomeShell(pass: _pass, watchAd: widget.watchAd),
        ),
      ),
    ),
  );
}
