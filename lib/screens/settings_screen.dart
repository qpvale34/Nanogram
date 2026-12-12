import 'player_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/nonogram_puzzle.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import '../widgets/neon_menu_button.dart';
import 'legal_screen.dart';

const String _kRepoIssuesUrl = 'https://github.com/qpvale34/Nanogram/issues';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.solvedCount = 0});

  final int solvedCount;

  Future<void> _shareApp(BuildContext context) async {
    GameFeedback.button(context);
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

  void _openSubpage(BuildContext context, Widget page) {
    GameFeedback.button(context);
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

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
            onPressed: () {
              GameFeedback.button(context);
              controller.resetDefaults();
            },
            child: Text(
              'Sıfırla',
              style: TextStyle(color: accent, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: <Widget>[
          NeonMenuButton(
            label: 'Ses ve Ortam',
            icon: Icons.volume_up_rounded,
            highlighted: true,
            neonColor: accent,
            onTap: () => _openSubpage(context, const _AudioSettingsPage()),
          ),
          const SizedBox(height: 16),
          NeonMenuButton(
            label: 'Etkileşim ve Erişilebilirlik',
            icon: Icons.touch_app_rounded,
            highlighted: true,
            neonColor: accent,
            onTap: () =>
                _openSubpage(context, const _InteractionSettingsPage()),
          ),
          const SizedBox(height: 16),
          NeonMenuButton(
            label: 'En Yüksek 10 Puan',
            icon: Icons.leaderboard_rounded,
            highlighted: true,
            neonColor: accent,
            onTap: () => _openSubpage(context, const LeaderboardScreen()),
          ),
          const SizedBox(height: 16),
          NeonMenuButton(
            label: 'Blok Animasyonu',
            icon: Icons.animation,
            highlighted: true,
            neonColor: accent,
            onTap: () => _openSubpage(context, const _PlacementPage()),
          ),
          const SizedBox(height: 16),
          NeonMenuButton(
            label: 'Renkler',
            icon: Icons.palette_rounded,
            highlighted: true,
            neonColor: accent,
            onTap: () => _openSubpage(context, const _ColorsSettingsPage()),
          ),
          const SizedBox(height: 16),
          NeonMenuButton(
            label: 'Hakkında Yasal ve Destek',
            icon: Icons.gavel_rounded,
            highlighted: true,
            neonColor: accent,
            onTap: () => _openSubpage(context, const _AboutLegalSupportPage()),
          ),
          const SizedBox(height: 16),
          NeonMenuButton(
            label: 'Paylaş',
            icon: Icons.share_rounded,
            highlighted: true,
            neonColor: accent,
            onTap: () => _shareApp(context),
          ),
        ],
      ),
    );
  }
}

class _AudioSettingsPage extends StatelessWidget {
  const _AudioSettingsPage();

  @override
  Widget build(BuildContext context) {
    final settings = GameSettingsScope.of(context);
    final controller = GameSettingsScope.controllerOf(context);
    final accent = settings.accent.color;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ses ve Ortam',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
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
        ],
      ),
    );
  }
}

class _InteractionSettingsPage extends StatelessWidget {
  const _InteractionSettingsPage();

  @override
  Widget build(BuildContext context) {
    final settings = GameSettingsScope.of(context);
    final controller = GameSettingsScope.controllerOf(context);
    final accent = settings.accent.color;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Etkileşim ve Erişilebilirlik',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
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
                onChanged: (value) {
                  GameFeedback.button(context);
                  controller.setMenuHapticsEnabled(value);
                },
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
                onChanged: (value) {
                  GameFeedback.button(context);
                  controller.setHapticsEnabled(value);
                },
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
                onChanged: (value) {
                  GameFeedback.button(context);
                  controller.setReducedMotion(value);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ColorsSettingsPage extends StatelessWidget {
  const _ColorsSettingsPage();

  @override
  Widget build(BuildContext context) {
    final settings = GameSettingsScope.of(context);
    final controller = GameSettingsScope.controllerOf(context);
    final accent = settings.accent.color;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Renkler',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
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
                      onSelected: (_) {
                        GameFeedback.button(context);
                        controller.setAccent(option);
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AboutLegalSupportPage extends StatelessWidget {
  const _AboutLegalSupportPage();

  Future<void> _copySupportUrl(BuildContext context) async {
    GameFeedback.button(context);
    await Clipboard.setData(const ClipboardData(text: _kRepoIssuesUrl));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Destek bağlantısı panoya kopyalandı: $_kRepoIssuesUrl'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = GameSettingsScope.of(context).accent.color;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Hakkında Yasal ve Destek',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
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
                  GameFeedback.button(context);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LegalScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Destek ve Hata Bildirimi',
            accent: accent,
            children: <Widget>[
              ListTile(
                leading: Icon(Icons.bug_report_rounded, color: accent),
                title: const Text(
                  'GitHub Issues ile Destek',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  _kRepoIssuesUrl,
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                trailing: IconButton(
                  tooltip: 'Bağlantıyı Kopyala',
                  icon: Icon(Icons.copy_rounded, color: accent),
                  onPressed: () => _copySupportUrl(context),
                ),
                onTap: () => _copySupportUrl(context),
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

class _PlacementPage extends StatelessWidget {
  const _PlacementPage();
  @override
  Widget build(BuildContext context) {
    final settings = GameSettingsScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Blok Animasyonu')),
      body: ListView(
        children: [
          for (final style in PlacementStyle.values)
            ListTile(
              title: Text(
                [
                  'Yukarıdan düşme',
                  'Yerinde büyüme',
                  'Spiral dönüş',
                ][style.index],
              ),
              leading: Icon(
                [
                  Icons.vertical_align_bottom,
                  Icons.zoom_out_map,
                  Icons.cyclone,
                ][style.index],
              ),
              trailing: settings.placementStyle == style
                  ? Icon(Icons.check_circle, color: settings.accent.color)
                  : null,
              onTap: () {
                GameFeedback.button(context);
                GameSettingsScope.controllerOf(context)
                    .setPlacementStyle(style);
              },
            ),
          if (settings.reducedMotion)
            const ListTile(
              title: Text('Hareket azaltma açıkken animasyonlar sınırlıdır.'),
            ),
        ],
      ),
    );
  }
}
