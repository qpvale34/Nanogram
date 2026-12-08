import 'package:flutter/material.dart';

import 'screens/home_shell.dart';

void main() {
  runApp(const Nanogram3DApp());
}

class Nanogram3DApp extends StatelessWidget {
  const Nanogram3DApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nanogram 3D',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0E1017),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD4AF37),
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
    );
  }
}
