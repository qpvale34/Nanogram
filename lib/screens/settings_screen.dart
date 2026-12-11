import 'package:flutter/material.dart';

import '../settings/game_settings.dart';
import 'legal_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = GameSettingsScope.of(context);
    final controller = GameSettingsScope.controllerOf(context);
    final accent = settings.accent.color;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ayarlar',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: controller.resetDefaults,
            child: Text(
              'Sıfırla',
              style: TextStyle(color: accent, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
          _SectionCard(
            title: 'Ses ve Ortam',
            accent: accent,
            children: <Widget>[
              _VolumeSliderTile(
                icon: Icons.volume_up_rounded,
                title: 'Efekt Ses Seviyesi',
                value: settings.effectsVolume,
                accent: accent,
                onChanged: controller.setEffectsVolume,
              ),
              const Divider(height: 1, color: Color(0x14FFFFFF)),
              _VolumeSliderTile(
                icon: Icons.library_music_rounded,
                title: 'Menü Müziği',
                value: settings.menuMusicVolume,
                accent: accent,
                onChanged: controller.setMenuMusicVolume,
              ),
              const Divider(height: 1, color: Color(0x14FFFFFF)),
              _VolumeSliderTile(
                icon: Icons.music_note_rounded,
                title: 'Oyun Müziği',
                value: settings.musicVolume,
                accent: accent,
                onChanged: controller.setMusicVolume,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Etkileşim ve Erişilebilirlik',
            accent: accent,
            children: <Widget>[
              SwitchListTile.adaptive(
                secondary: Icon(Icons.touch_app_rounded, color: accent),
                title: const Text(
                  'Menü Dokunsal Geri Bildirimi',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Menü ve düğme dokunuşlarında hafif titreşim',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                value: settings.menuHapticsEnabled,
                activeThumbColor: accent,
                onChanged: controller.setMenuHapticsEnabled,
              ),
              const Divider(height: 1, color: Color(0x14FFFFFF)),
              SwitchListTile.adaptive(
                secondary: Icon(Icons.vibration_rounded, color: accent),
                title: const Text(
                  'Oyun Dokunsal Geri Bildirimi',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Blok yerleştirme ve kupa tamamlamada titreşim',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                value: settings.hapticsEnabled,
                activeThumbColor: accent,
                onChanged: controller.setHapticsEnabled,
              ),
              const Divider(height: 1, color: Color(0x14FFFFFF)),
              SwitchListTile.adaptive(
                secondary: Icon(Icons.motion_photos_off_rounded, color: accent),
                title: const Text(
                  'Azaltılmış Hareket',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Geçiş animasyonlarını ve görsel efektleri sadeleştirir',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                value: settings.reducedMotion,
                activeThumbColor: accent,
                onChanged: controller.setReducedMotion,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Vurgu Rengi',
            accent: accent,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: GameAccent.values.map((option) {
                    final selected = option == settings.accent;
                    return ChoiceChip(
                      label: Text(option.label),
                      selected: selected,
                      avatar: CircleAvatar(
                        backgroundColor: option.color,
                        radius: 8,
                      ),
                      selectedColor: option.color.withValues(alpha: 0.22),
                      side: BorderSide(
                        color: selected
                            ? option.color
                            : Colors.white.withValues(alpha: 0.12),
                      ),
                      labelStyle: TextStyle(
                        color: selected ? option.color : Colors.white70,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                      onSelected: (_) => controller.setAccent(option),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Bilgi ve Yasal',
            accent: accent,
            children: <Widget>[
              ListTile(
                leading: Icon(Icons.gavel_rounded, color: accent),
                title: const Text(
                  'Hakkında ve Yasal',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Gizlilik politikası, kullanım koşulları ve sürüm bilgileri',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white54,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LegalScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.accent,
    required this.children,
  });

  final String title;
  final Color accent;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF141720),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(children: children),
          ),
        ),
      ],
    );
  }
}

class _VolumeSliderTile extends StatelessWidget {
  const _VolumeSliderTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final double value;
  final Color accent;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '%${(value * 100).round()}',
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          Slider(
            value: value,
            activeColor: accent,
            inactiveColor: Colors.white12,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
