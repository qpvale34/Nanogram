import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../settings/game_settings.dart';
import 'neon_menu_button.dart';

enum _BenchAction { library, resetView, restart, quickSolve }

class BenchTools extends StatelessWidget {
  const BenchTools({
    super.key,
    required this.onLibrary,
    required this.onRestart,
    required this.onResetView,
    required this.onQuickSolve,
    this.onOpened,
    this.onCanceled,
  });

  final VoidCallback onLibrary;
  final VoidCallback onRestart;
  final VoidCallback onResetView;
  final VoidCallback onQuickSolve;
  final VoidCallback? onOpened;
  final VoidCallback? onCanceled;

  Future<void> _openDialog(BuildContext context) async {
    onOpened?.call();
    final action = await showDialog<_BenchAction>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => const _BenchToolsDialog(),
    );
    if (!context.mounted) return;
    if (action == null) {
      onCanceled?.call();
      return;
    }
    switch (action) {
      case _BenchAction.library:
        onLibrary();
      case _BenchAction.resetView:
        onResetView();
      case _BenchAction.restart:
        onRestart();
      case _BenchAction.quickSolve:
        onQuickSolve();
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const ValueKey('bench_tools'),
      tooltip: context.tr('Masa araçları', 'Workbench tools'),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 38, height: 44),
      icon: const Icon(Icons.more_vert),
      onPressed: () => _openDialog(context),
    );
  }
}

class _BenchToolsDialog extends StatelessWidget {
  const _BenchToolsDialog();

  static const Color _navySurface = Color(0xFF0A142D);
  static const Color _cyanAccent = Color(0xFF22D3EE);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const ValueKey('bench_dialog'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Container(
          decoration: BoxDecoration(
            color: _navySurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _cyanAccent.withValues(alpha: 0.65),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: _cyanAccent.withValues(alpha: 0.22),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NeonMenuButton(
                  label: context.tr('Aşamalar ve kayıtlar', 'Stages & saves'),
                  icon: Icons.collections_bookmark_rounded,
                  highlighted: true,
                  neonColor: _cyanAccent,
                  onTap: () => Navigator.of(context).pop(_BenchAction.library),
                ),
                const SizedBox(height: 10),
                NeonMenuButton(
                  key: const ValueKey('reset_view'),
                  label: context.tr('Bakış açısını sıfırla', 'Reset view'),
                  icon: Icons.center_focus_strong_rounded,
                  highlighted: false,
                  neonColor: _cyanAccent,
                  onTap: () =>
                      Navigator.of(context).pop(_BenchAction.resetView),
                ),
                const SizedBox(height: 10),
                NeonMenuButton(
                  label: context.tr('Sıfırdan başla', 'Start over'),
                  icon: Icons.restart_alt_rounded,
                  highlighted: false,
                  neonColor: _cyanAccent,
                  onTap: () => Navigator.of(context).pop(_BenchAction.restart),
                ),
                const SizedBox(height: 10),
                NeonMenuButton(
                  label: context.tr('Hızlı Çöz', 'Quick Solve'),
                  icon: Icons.bolt_rounded,
                  highlighted: false,
                  neonColor: _cyanAccent,
                  onTap: () =>
                      Navigator.of(context).pop(_BenchAction.quickSolve),
                ),
                const SizedBox(height: 10),
                Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile.adaptive(
                    key: const ValueKey('auto_rotate_preview_switch'),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                    activeThumbColor: _cyanAccent,
                    title: Text(
                      context.tr(
                        'Model kendi etrafında dönsün',
                        'Spin the model automatically',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    value: GameSettingsScope.of(context).autoRotatePreview,
                    onChanged: (enabled) {
                      GameSettingsScope.controllerOf(context)
                          .setAutoRotatePreview(enabled);
                    },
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
