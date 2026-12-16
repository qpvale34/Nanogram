import '../free/blueprints.dart';
import '../free/free_mesh.dart';
import '../l10n/language.dart';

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
    this.classicHard = false,
    this.canContinueClassic = false,
    this.onClassic,
    this.nanogramHard = false,
    this.hexHard = false,
    this.canContinueNano = false,
    this.canContinueHex = false,
    this.onDifficultyChanged,
  });

  final Set<String> solvedIds;
  final bool premium;
  final VoidCallback onPremium;
  final VoidCallback onFreeContinue;
  final bool classicHard, canContinueClassic;
  final void Function(bool fresh, bool hard)? onClassic;
  final bool nanogramHard;
  final bool hexHard;
  final bool canContinueNano, canContinueHex;
  final void Function(bool hex, bool hard)? onDifficultyChanged;

  Future<void> _choose(
    BuildContext context, {
    required bool hex,
    bool classic = false,
  }) async {
    GameFeedback.button(context);
    final result = await Navigator.of(context).push<({bool fresh, bool hard})>(
      MaterialPageRoute<({bool fresh, bool hard})>(
        builder: (_) => _ModeSelectScreen(
          hex: hex,
          classic: classic,
          initialHard: classic
              ? classicHard
              : hex
              ? hexHard
              : nanogramHard,
          canContinue: classic
              ? canContinueClassic
              : hex
              ? canContinueHex
              : canContinueNano,
        ),
      ),
    );
    if (!context.mounted || result == null) return;
    GameFeedback.button(context);
    if (classic) {
      onClassic?.call(result.fresh, result.hard);
      return;
    }
    onDifficultyChanged?.call(hex, result.hard);
    if (hex) {
      (result.fresh ? onFreeMode : onFreeContinue)();
    } else {
      (result.fresh ? onNewGame : onContinue)();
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
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 720;
            // Leave room for all five controls, the legal link and the masthead.
            final heroHeight = (constraints.maxHeight - (compact ? 390 : 505))
                .clamp(100.0, 480.0);
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 16).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!compact) ...const [
                          Icon(
                            Icons.view_in_ar_outlined,
                            size: 42,
                            color: cyan,
                          ),
                          SizedBox(height: 10),
                        ],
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
                      ],
                    ),
                    SizedBox(
                      height: heroHeight,
                      child: ClipRect(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 1,
                            // The pedestal projects farther below the pivot
                            // than the heart extends above it.
                            child: FractionalTranslation(
                              translation: const Offset(0, -.15),
                              child: Glb3DViewer(
                                assetPath: kBuiltInPuzzles.first.glbAssetPath,
                                initialZoom: 1.65,
                                materialStyle: MaterialStyle.metal,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          NeonMenuButton(
                            compact: compact,
                            key: const ValueKey('classic_mode_button'),
                            label: 'Nanogram 3D',
                            icon: Icons.play_arrow_rounded,
                            highlighted: true,
                            neonColor: cyan,
                            onTap: () =>
                                _choose(context, hex: false, classic: true),
                          ),
                          SizedBox(height: compact ? 6 : 10),
                          NeonMenuButton(
                            compact: compact,
                            key: const ValueKey('menu_new_game_button'),
                            label: 'Dihegram 3D',
                            icon: Icons.play_arrow_rounded,
                            highlighted: true,
                            neonColor: cyan,
                            onTap: () => _choose(context, hex: false),
                          ),
                          SizedBox(height: compact ? 6 : 10),
                          NeonMenuButton(
                            compact: compact,
                            key: const ValueKey('free_mode_button'),
                            label: 'Hekzagram 3D',
                            icon: Icons.play_arrow_rounded,
                            highlighted: true,
                            neonColor: cyan,
                            onTap: () => _choose(context, hex: true),
                          ),
                          SizedBox(height: compact ? 6 : 10),
                          NeonMenuButton(
                            compact: compact,
                            key: const ValueKey('menu_premium'),
                            label: premium
                                ? context.tr('PREMIUM AKTİF', 'PREMIUM ACTIVE')
                                : 'PREMIUM',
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
                          SizedBox(height: compact ? 6 : 10),
                          NeonMenuButton(
                            compact: compact,
                            key: const ValueKey('menu_settings_button'),
                            label: context.tr('AYARLAR', 'SETTINGS'),
                            icon: Icons.settings_rounded,
                            highlighted: true,
                            neonColor: cyan,
                            onTap: () {
                              GameFeedback.button(context);
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => SettingsScreen(
                                    solvedCount: solvedIds.length,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              GameFeedback.button(context);
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const LegalScreen(),
                                ),
                              );
                            },
                            child: Text(
                              context.tr(
                                'Gizlilik ve kullanım sözleşmesi',
                                'Privacy and terms of use',
                              ),
                              style: const TextStyle(
                                color: Color(0xFF9DBAC7),
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ModeSelectScreen extends StatefulWidget {
  const _ModeSelectScreen({
    required this.hex,
    required this.classic,
    required this.initialHard,
    required this.canContinue,
  });
  final bool canContinue;

  final bool hex, classic;
  final bool initialHard;

  @override
  State<_ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends State<_ModeSelectScreen> {
  static const _cyan = Color(0xFF53DFF6);
  late bool _hard = widget.initialHard;
  late final Future<GlbMeshData> _thumbnail = widget.hex
      ? FreeMesh.load(blueprints.first).then((m) => m.full)
      : GlbLoader.fromAsset(kBuiltInPuzzles.first.glbAssetPath);

  @override
  Widget build(BuildContext context) {
    final name = widget.hex
        ? 'Hekzagram 3D'
        : widget.classic
        ? 'Nanogram 3D'
        : 'Dihegram 3D';
    return Scaffold(
      backgroundColor: const Color(0xFF020C14),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: _cyan,
        centerTitle: true,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFFE4FCFF),
              shadows: [Shadow(color: _cyan, blurRadius: 12)],
            ),
          ),
        ),
      ),
      body: DecoratedBox(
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 24).clamp(0.0, 9999.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: (constraints.maxHeight * 0.25).clamp(
                        100.0,
                        170.0,
                      ),
                      child: widget.classic
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.grid_on_rounded,
                                  color: _cyan,
                                  size: 36,
                                ),
                                const SizedBox(height: 6),
                                Flexible(
                                  child: Center(
                                    child: Text(
                                      context.tr(
                                        'Sayılar aynı renkteki ardışık blokları gösterir. Aynı renkli gruplar arasında boşluk bırak. Farklı renkler bitişebilir. X boş hücreyi işaretler.',
                                        'Numbers count consecutive blocks of one color. Leave a gap between groups of the same color. Different colors can touch. X marks an empty cell.',
                                      ),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : GlbMeshIcon(mesh: _thumbnail, zoom: 1.4),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF071A2C),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _cyan.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _DifficultyChip(
                              key: const ValueKey('difficulty_easy'),
                              label: context.tr('Kolay', 'Easy'),
                              selected: !_hard,
                              onTap: () {
                                GameFeedback.button(context);
                                setState(() => _hard = false);
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _DifficultyChip(
                              key: const ValueKey('difficulty_hard'),
                              label: context.tr('Zor', 'Hard'),
                              selected: _hard,
                              onTap: () {
                                GameFeedback.button(context);
                                setState(() => _hard = true);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _hard
                          ? context.tr(
                              'Hata yaparsan bu modele baştan başlarsın.',
                              'If you make a mistake, you restart this model.',
                            )
                          : context.tr(
                              'Hata yaparsan doğru blokların yerinde kalır.',
                              'If you make a mistake, your correct blocks stay in place.',
                            ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFB7DCE8),
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 20),
                    NeonMenuButton(
                      key: const ValueKey('mode_new_game'),
                      label: context.tr('YENİ OYUN', 'NEW GAME'),
                      icon: Icons.add_rounded,
                      highlighted: true,
                      neonColor: _cyan,
                      onTap: () =>
                          Navigator.pop(context, (fresh: true, hard: _hard)),
                    ),
                    const SizedBox(height: 12),
                    NeonMenuButton(
                      key: const ValueKey('mode_continue'),
                      enabled: widget.canContinue,
                      label: context.tr('DEVAM ET', 'CONTINUE'),
                      icon: Icons.play_arrow_rounded,
                      highlighted: true,
                      neonColor: _cyan,
                      onTap: () =>
                          Navigator.pop(context, (fresh: false, hard: _hard)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DifficultyChip extends StatelessWidget {
  const _DifficultyChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const cyan = Color(0xFF53DFF6);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? cyan.withValues(alpha: 0.22) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: selected ? Border.all(color: cyan) : null,
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF8AAEC0),
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
