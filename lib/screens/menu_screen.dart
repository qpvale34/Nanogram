import '../widgets/gold_cup.dart';
import 'challenge_screen.dart';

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
    required this.onChallenge,
  });

  final Set<String> solvedIds;
  final bool hasStartedPlay;
  final VoidCallback onContinue;
  final VoidCallback onNewGame;
  final ValueChanged<ChallengeMode> onChallenge;
  Future<void> _choose(BuildContext context) async {
    GameFeedback.button(context);
    final mode = await showModalBottomSheet<ChallengeMode>(
      context: context,
      backgroundColor: const Color(0xff061827),
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'REKABET',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  color: Colors.white,
                ),
              ),
              for (final mode in ChallengeMode.values) ...[
                const SizedBox(height: 18),
                NeonMenuButton(
                  label: mode == ChallengeMode.sprint
                      ? 'SÜRE YARIŞI'
                      : 'HAFIZA DÜELLOSU',
                  icon: mode == ChallengeMode.sprint
                      ? Icons.timer
                      : Icons.psychology,
                  highlighted: true,
                  neonColor: const Color(0xff53dff6),
                  onTap: () {
                    GameFeedback.button(context);
                    Navigator.pop(context, mode);
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  mode == ChallengeMode.sprint
                      ? '45 saniyede hedef madeni bul, seri yap.'
                      : 'Yanan madenleri sırayla seç. Üç canın var.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (mode != null && context.mounted) onChallenge(mode);
  }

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
                  label: 'YENİ OYUN',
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
                  key: const ValueKey('challenge_button'),
                  label: 'REKABET MODLARI',
                  icon: Icons.bolt,
                  highlighted: true,
                  neonColor: cyan,
                  onTap: () => _choose(context),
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
