import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/nonogram_puzzle.dart';
import '../services/game_feedback.dart';
import '../viewer/glb_3d_viewer.dart';
import 'legal_screen.dart';
import 'settings_screen.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({
    super.key,
    required this.solvedIds,
    required this.hasStartedPlay,
    required this.onContinue,
    required this.onNewGame,
  });

  final Set<String> solvedIds;
  final bool hasStartedPlay;
  final VoidCallback onContinue;
  final VoidCallback onNewGame;

  Future<void> _shareApp(BuildContext context) async {
    GameFeedback.button(context);
    final solvedCount = solvedIds.length;
    final totalCount = kBuiltInPuzzles.length;
    await SharePlus.instance.share(
      ShareParams(
        text:
            'Nanogram 3D ile $solvedCount/$totalCount kupa tamamladım! '
            'Kendi kupanı inşa et: https://github.com/qpvale34/Nanogram',
        subject: 'Nanogram 3D',
      ),
    );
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
                  height: (constraints.maxHeight * 0.39).clamp(210.0, 360.0),
                  child: Glb3DViewer(
                    assetPath: kBuiltInPuzzles.first.glbAssetPath,
                    initialZoom: 1.55,
                    materialStyle: MaterialStyle.glass,
                  ),
                ),
                _NeonMenuButton(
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
                const SizedBox(height: 16),
                _NeonMenuButton(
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
                const SizedBox(height: 36),
                Row(
                  children: [
                    Expanded(
                      child: _GlassIconAction(
                        key: const ValueKey('menu_settings_button'),
                        icon: Icons.settings_rounded,
                        label: 'AYARLAR',
                        neonColor: cyan,
                        onTap: () {
                          GameFeedback.button(context);
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const SettingsScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _GlassIconAction(
                        icon: Icons.share_rounded,
                        label: 'PAYLAŞ',
                        neonColor: cyan,
                        onTap: () => _shareApp(context),
                      ),
                    ),
                  ],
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

class _NeonMenuButton extends StatelessWidget {
  const _NeonMenuButton({
    super.key,
    required this.label,
    required this.icon,
    required this.highlighted,
    required this.neonColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool highlighted;
  final Color neonColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: highlighted
                ? LinearGradient(
                    colors: [const Color(0xFF08708E), const Color(0xFF123252)],
                  )
                : null,
            color: highlighted
                ? null
                : const Color(0xFF0E1B3A).withValues(alpha: 0.78),
            border: Border.all(
              color: highlighted
                  ? neonColor
                  : neonColor.withValues(alpha: 0.45),
              width: highlighted ? 1.8 : 1.2,
            ),
            boxShadow: highlighted
                ? [
                    BoxShadow(
                      color: neonColor.withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 24),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassIconAction extends StatelessWidget {
  const _GlassIconAction({
    super.key,
    required this.icon,
    required this.label,
    required this.neonColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color neonColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: const Color(0xFF0E1B3A).withValues(alpha: 0.72),
            border: Border.all(color: neonColor.withValues(alpha: 0.32)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: neonColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
