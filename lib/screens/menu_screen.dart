import '../widgets/gold_cup.dart';
import '../free/blueprints.dart';
import '../free/free_mesh.dart';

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
    required this.onFreeContinue,
    required this.onPremium,
    required this.premium,
    required this.onContinue,
    required this.onNewGame,
    required this.onFreeMode,
  });

  final Set<String> solvedIds;
  final bool premium;
  final VoidCallback onPremium;
  final VoidCallback onFreeContinue;
  Future<void> _choose(BuildContext context, {required bool hex}) async {
    GameFeedback.button(context);
    const cyan = Color(0xff53dff6);
    final name = hex ? 'Hekzagram 3D' : 'Nanogram 3D';
    final thumbnail = hex
        ? FreeMesh.load(blueprints.first).then((m) => m.full)
        : GlbLoader.fromAsset(kBuiltInPuzzles.first.glbAssetPath);
    final fresh = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xff071a2c),
        insetPadding: const EdgeInsets.all(22),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: cyan),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const SizedBox(width: 44),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kapat',
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, color: cyan),
                  ),
                ],
              ),
              SizedBox(
                height: 126,
                child: GlbMeshIcon(mesh: thumbnail, zoom: 1.4),
              ),
              const SizedBox(height: 12),
              NeonMenuButton(
                key: const ValueKey('mode_new_game'),
                label: 'YENİ OYUN',
                icon: Icons.add_rounded,
                highlighted: true,
                neonColor: cyan,
                onTap: () => Navigator.pop(ctx, true),
              ),
              const SizedBox(height: 10),
              NeonMenuButton(
                key: const ValueKey('mode_continue'),
                label: 'DEVAM ET',
                icon: Icons.play_arrow_rounded,
                highlighted: true,
                neonColor: cyan,
                onTap: () => Navigator.pop(ctx, false),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || fresh == null) return;
    GameFeedback.button(context);
    if (hex) {
      (fresh ? onFreeMode : onFreeContinue)();
    } else {
      (fresh ? onNewGame : onContinue)();
    }
  }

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
                  key: const ValueKey('menu_new_game_button'),
                  label: 'Nanogram 3D',
                  icon: Icons.play_arrow_rounded,
                  highlighted: true,
                  neonColor: cyan,
                  onTap: () => _choose(context, hex: false),
                ),
                const SizedBox(height: 10),
                NeonMenuButton(
                  key: const ValueKey('free_mode_button'),
                  label: 'Hekzagram 3D',
                  icon: Icons.explore_rounded,
                  highlighted: true,
                  neonColor: cyan,
                  onTap: () => _choose(context, hex: true),
                ),
                const SizedBox(height: 10),
                NeonMenuButton(
                  key: const ValueKey('menu_premium'),
                  label: premium ? 'PREMIUM AKTİF' : 'PREMIUM',
                  icon: premium
                      ? Icons.workspace_premium_rounded
                      : Icons.diamond_outlined,
                  highlighted: true,
                  neonColor: const Color(0xffffd374),
                  onTap: () {
                    GameFeedback.button(context);
                    onPremium();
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
