import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'services/premium_pass.dart';
import 'services/sample_ads.dart';
import 'services/score_trash.dart';

import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_shell.dart';
import 'nanodoku/islands.dart';
import 'settings/game_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  runApp(Nanogram3DApp.nanodoku(showAds: android));
}

class Nanogram3DApp extends StatefulWidget {
  const Nanogram3DApp({super.key, this.showAds = false, this.watchAd})
    : campaign = false,
      banner = null;
  const Nanogram3DApp.nanodoku({
    super.key,
    this.showAds = false,
    this.watchAd,
    this.banner,
  }) : campaign = true;
  final Widget? banner;
  final bool campaign;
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
  final _pass = PremiumPass();
  final _nanoAds = ValueNotifier<bool>(false);
  @override
  void initState() {
    super.initState();
    _controller.load();
    if (!widget.campaign) _pass.restore();
    ScoreTrash.list().ignore();
  }

  @override
  void dispose() {
    _controller.dispose();
    _pass.dispose();
    _nanoAds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GameSettingsScope(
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
              listenable: widget.campaign ? _nanoAds : _pass,
              child: child!,
              builder: (context, navigator) {
                final fits = media.size.width - media.padding.horizontal >= 320;
                final show =
                    widget.showAds &&
                    fits &&
                    (widget.campaign
                        ? _nanoAds.value &&
                              media.size.height -
                                      media.padding.top -
                                      media.viewInsets.bottom >=
                                  320
                        : _pass.ready &&
                              !_pass.active &&
                              !_pass.renewalDue &&
                              media.size.height - media.padding.vertical >=
                                  580 &&
                              media.viewInsets.bottom == 0);
                return ColoredBox(
                  color: const Color(0xff07111e),
                  child: Column(
                    children: [
                      if (show)
                        SafeArea(
                          key: widget.campaign
                              ? const ValueKey('nano_banner')
                              : null,
                          bottom: false,
                          child: widget.banner ?? const SampleBanner(),
                        ),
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
        title: 'Nanodoku',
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
        home: widget.campaign
            ? IslandMap(
                showAds: widget.showAds,
                watchAd: widget.watchAd,
                onAdsChanged: (enabled) => _nanoAds.value = enabled,
              )
            : HomeShell(pass: _pass, watchAd: widget.watchAd),
      ),
    ),
  );
}
