import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/home_shell.dart';
import 'settings/game_settings.dart';

void main() {
  runApp(const Nanogram3DApp());
}

class Nanogram3DApp extends StatefulWidget {
  const Nanogram3DApp({super.key});
  @override
  State<Nanogram3DApp> createState() => _Nanogram3DAppState();
}

class _Nanogram3DAppState extends State<Nanogram3DApp> {
  final _controller = GameSettingsController();
  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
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
            child: child!,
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
        home: const HomeShell(),
      ),
    ),
  );
}
