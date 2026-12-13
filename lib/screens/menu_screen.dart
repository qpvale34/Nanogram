import '../widgets/gold_cup.dart';

import 'package:flutter/material.dart';

import '../models/nonogram_puzzle.dart';
import '../services/game_feedback.dart';
import '../viewer/glb_3d_viewer.dart';
import '../widgets/neon_menu_button.dart';
import 'legal_screen.dart';
import 'settings_screen.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({
    super.key,
    required this.solvedIds,
    required this.hasStartedPlay,
    required this.onContinue,
    required this.onNewGame,
    required this.onFreeMode,
  });

  final Set<String> solvedIds;
  final bool hasStartedPlay;
  final VoidCallback onContinue;
  final VoidCallback onNewGame;
  final VoidCallback onFreeMode;

  @override
  Widget build(BuildContext context) {
    const cyan = Color(0xFF53DFF6);
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.5),
          radius: 1.3,
          colors: [Color(0xFF133C4E), Color(0xFF051421), Color(0xFF020C14)],
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.view_in_ar_outlined, size: 42, color: cyan),
                const SizedBox(height: 12),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'NANOGRAM 3D',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                      color: Color(0xFFE4FCFF),
                      shadows: [Shadow(color: cyan, blurRadius: 16)],
                    ),
                  ),
                ),
                SizedBox(
                  height: (constraints.maxHeight * 0.30).clamp(135.0, 300.0),
                  child: kBuiltInPuzzles.every((p) => solvedIds.contains(p.id))
                      ? const GoldCup()
                      : Glb3DViewer(
                          assetPath: kBuiltInPuzzles.first.glbAssetPath,
                          initialZoom: 1.55,
                          materialStyle: MaterialStyle.metal,
                        ),
                ),
                NeonMenuButton(
                  key: const ValueKey('play_button'),
                  label: 'OYUNA DEVAM ET',
                  icon: Icons.play_arrow_rounded,
                  highlighted: true,
                  neonColor: cyan,
                  onTap: () {
                    GameFeedback.button(context);
                    onContinue();
                  },
                ),
                const SizedBox(height: 10),
                NeonMenuButton(
                  key: const ValueKey('menu_new_game_button'),
                  label: 'Nanogram 3D',
                  icon: Icons.play_arrow_rounded,
                  highlighted: true,
                  neonColor: cyan,
                  onTap: () {
                    GameFeedback.button(context);
                    onNewGame();
                  },
                ),
                const SizedBox(height: 10),
                NeonMenuButton(
                  key: const ValueKey('free_mode_button'),
                  label: 'Hekzagram 3D',
                  icon: Icons.explore_rounded,
                  highlighted: true,
                  neonColor: cyan,
                  onTap: () {
                    GameFeedback.button(context);
                    onFreeMode();
                  },
                ),
                const SizedBox(height: 10),
                NeonMenuButton(
                  key: const ValueKey('menu_settings_button'),
                  label: 'AYARLAR',
                  icon: Icons.settings_rounded,
                  highlighted: true,
                  neonColor: cyan,
                  onTap: () {
                    GameFeedback.button(context);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            SettingsScreen(solvedCount: solvedIds.length),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: () {
                    GameFeedback.button(context);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LegalScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Gizlilik ve kullanım sözleşmesi',
                    style: TextStyle(color: Color(0xFF9DBAC7), fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
