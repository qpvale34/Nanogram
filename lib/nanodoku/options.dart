import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../settings/game_settings.dart';

void showNanoOptions(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0F172A),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => const _NanoOptionsSheet(),
  );
}

class _NanoOptionsSheet extends StatelessWidget {
  const _NanoOptionsSheet();

  static const _mint = Color(0xFF34D399);

  @override
  Widget build(BuildContext context) {
    final s = GameSettingsScope.of(context);
    final c = GameSettingsScope.controllerOf(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              context.tr('Seçenekler', 'Options'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: _mint,
              title: Text(
                context.tr('İngilizce', 'English'),
                style: const TextStyle(color: Colors.white),
              ),
              value: s.english,
              onChanged: c.setEnglish,
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: _mint,
              title: Text(
                context.tr('Titreşim', 'Haptics'),
                style: const TextStyle(color: Colors.white),
              ),
              value: s.hapticsEnabled && s.menuHapticsEnabled,
              onChanged: (v) {
                c.setMenuHapticsEnabled(v);
                c.setHapticsEnabled(v);
              },
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: _mint,
              title: Text(
                context.tr('Hareketi Azalt', 'Reduce Motion'),
                style: const TextStyle(color: Colors.white),
              ),
              value: s.reducedMotion,
              onChanged: c.setReducedMotion,
            ),
            _slider(
              context.tr('Efektler', 'Effects'),
              s.effectsVolume,
              c.setEffectsVolume,
            ),
            _slider(context.tr('Müzik', 'Music'), s.musicVolume, (v) {
              c.setMenuMusicVolume(v);
              c.setMusicVolume(v);
            }),
          ],
        ),
      ),
    );
  }

  Widget _slider(String label, double value, ValueChanged<double> onChanged) {
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(label, style: const TextStyle(color: Colors.white70)),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(0.0, 1.0),
            activeColor: _mint,
            inactiveColor: Colors.white24,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
