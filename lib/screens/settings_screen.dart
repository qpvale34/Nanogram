import 'shop_screen.dart';
import 'player_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/language.dart';
import '../models/nonogram_puzzle.dart';
import '../services/game_data_reset.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import '../viewer/slot_style.dart';
import '../widgets/neon_menu_button.dart';
import '../services/sample_ads.dart';
import 'legal_screen.dart';

const String _kRepoIssuesUrl = 'https://github.com/qpvale34/Nanogram/issues';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    this.solvedCount = 0,
    required this.premium,
    required this.onPremium,
    this.onSupport,
  });

  final int solvedCount;
  final bool premium;
  final VoidCallback onPremium;
  final VoidCallback? onSupport;

  Future<void> _shareApp(BuildContext context) async {
    GameFeedback.button(context);
    final totalCount = kBuiltInPuzzles.length;
    await SharePlus.instance.share(
      ShareParams(
        text: context.tr(
          'Nanogram 3D ile $solvedCount/$totalCount kupa tamamladım! '
              'Kendi kupanı inşa et: https://github.com/qpvale34/Nanogram',
          'I completed $solvedCount/$totalCount trophies in Nanogram 3D! '
              'Build your own trophy: https://github.com/qpvale34/Nanogram',
        ),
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
        title: Text(
          context.tr('Ayarlar', 'Settings'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              GameFeedback.button(context);
              controller.resetDefaults();
            },
            child: Text(
              context.tr('Sıfırla', 'Reset'),
              style: TextStyle(color: accent, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            NeonMenuButton(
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
            const SizedBox(height: 16),
            NeonMenuButton(
              key: const ValueKey('menu_shop'),
              label: 'Premium Shop',
              icon: Icons.diamond_rounded,
              highlighted: true,
              neonColor: accent,
              onTap: () => ShopScreen.open(context),
            ),
            if (!premium && onSupport != null) ...[
              const SizedBox(height: 16),
              NeonMenuButton(
                key: const ValueKey('settings_support'),
                label: context.tr('Destek ol', 'Support us'),
                icon: Icons.favorite_rounded,
                highlighted: true,
                neonColor: const Color(0xffff7489),
                onTap: () {
                  GameFeedback.button(context);
                  onSupport!();
                },
              ),
            ],
            const SizedBox(height: 16),
            NeonMenuButton(
              label: context.tr('Ses ve Ortam', 'Sound & Audio'),
              icon: Icons.volume_up_rounded,
              highlighted: true,
              neonColor: accent,
              onTap: () => _openSubpage(context, const _AudioSettingsPage()),
            ),
            const SizedBox(height: 16),
            NeonMenuButton(
              label: context.tr(
                'Etkileşim ve Erişilebilirlik',
                'Interaction & Accessibility',
              ),
              icon: Icons.touch_app_rounded,
              highlighted: true,
              neonColor: accent,
              onTap: () =>
                  _openSubpage(context, const _InteractionSettingsPage()),
            ),
            const SizedBox(height: 16),
            NeonMenuButton(
              label: context.tr('En Yüksek 10 Puan', 'Top 10 Scores'),
              icon: Icons.leaderboard_rounded,
              highlighted: true,
              neonColor: accent,
              onTap: () => _openSubpage(context, const LeaderboardScreen()),
            ),
            const SizedBox(height: 16),
            NeonMenuButton(
              label: context.tr('Blok Animasyonu', 'Block Animation'),
              icon: Icons.animation,
              highlighted: true,
              neonColor: accent,
              onTap: () => _openSubpage(context, const _PlacementPage()),
            ),
            const SizedBox(height: 16),
            NeonMenuButton(
              key: const ValueKey('language_settings'),
              label: 'Dil / Language',
              icon: Icons.language_rounded,
              highlighted: true,
              neonColor: accent,
              onTap: () => _openSubpage(context, const _LanguageSettingsPage()),
            ),
            const SizedBox(height: 16),
            NeonMenuButton(
              key: const ValueKey('slot_style'),
              label: context.tr('Boş blok görünümü', 'Empty block style'),
              icon: Icons.grid_view_rounded,
              highlighted: true,
              neonColor: accent,
              onTap: () => _openSubpage(context, const _SlotStylePage()),
            ),
            const SizedBox(height: 16),
            NeonMenuButton(
              key: const ValueKey('reset_data'),
              label: context.tr('Tüm verileri sıfırla', 'Reset all data'),
              icon: Icons.delete_sweep_rounded,
              highlighted: true,
              neonColor: accent,
              onTap: () =>
                  _openSubpage(context, const _ResetDataSettingsPage()),
            ),
            const SizedBox(height: 16),
            NeonMenuButton(
              label: context.tr(
                'Hakkında Yasal ve Destek',
                'About, Legal & Support',
              ),
              icon: Icons.gavel_rounded,
              highlighted: true,
              neonColor: accent,
              onTap: () =>
                  _openSubpage(context, const _AboutLegalSupportPage()),
            ),
            const SizedBox(height: 16),
            NeonMenuButton(
              label: context.tr('Paylaş', 'Share'),
              icon: Icons.share_rounded,
              highlighted: true,
              neonColor: accent,
              onTap: () => _shareApp(context),
            ),
          ],
        ),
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
        title: Text(
          context.tr('Ses ve Ortam', 'Sound & Audio'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
          _SectionCard(
            title: context.tr('Ses ve Ortam', 'Sound & Audio'),
            accent: accent,
            children: <Widget>[
              _VolumeSliderTile(
                icon: Icons.volume_up_rounded,
                title: context.tr('Efekt Ses Seviyesi', 'Effects Volume'),
                value: settings.effectsVolume,
                accent: accent,
                onChanged: controller.setEffectsVolume,
              ),
              const Divider(height: 1, color: Color(0x14FFFFFF)),
              _VolumeSliderTile(
                icon: Icons.library_music_rounded,
                title: context.tr('Menü Müziği', 'Menu Music'),
                value: settings.menuMusicVolume,
                accent: accent,
                onChanged: controller.setMenuMusicVolume,
              ),
              const Divider(height: 1, color: Color(0x14FFFFFF)),
              _VolumeSliderTile(
                icon: Icons.music_note_rounded,
                title: context.tr('Oyun Müziği', 'Game Music'),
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
        title: Text(
          context.tr(
            'Etkileşim ve Erişilebilirlik',
            'Interaction & Accessibility',
          ),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
          _SectionCard(
            title: context.tr(
              'Etkileşim ve Erişilebilirlik',
              'Interaction & Accessibility',
            ),
            accent: accent,
            children: <Widget>[
              SwitchListTile.adaptive(
                secondary: Icon(Icons.touch_app_rounded, color: accent),
                title: Text(
                  context.tr('Menü Dokunsal Geri Bildirimi', 'Menu Haptics'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  context.tr(
                    'Menü ve düğme dokunuşlarında hafif titreşim',
                    'Subtle vibration on menu and button taps',
                  ),
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
                ),
                value: settings.menuHapticsEnabled,
                activeThumbColor: accent,
                onChanged: (value) {
                  controller.setMenuHapticsEnabled(value);
                  GameFeedback.button(context);
                },
              ),
              const Divider(height: 1, color: Color(0x14FFFFFF)),
              SwitchListTile.adaptive(
                secondary: Icon(Icons.vibration_rounded, color: accent),
                title: Text(
                  context.tr('Oyun Dokunsal Geri Bildirimi', 'Game Haptics'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  context.tr(
                    'Blok yerleştirme ve kupa tamamlamada titreşim',
                    'Vibration on block placement and trophy completion',
                  ),
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
                ),
                value: settings.hapticsEnabled,
                activeThumbColor: accent,
                onChanged: (value) {
                  controller.setHapticsEnabled(value);
                  if (value) GameFeedback.block(context);
                },
              ),
              const Divider(height: 1, color: Color(0x14FFFFFF)),
              SwitchListTile.adaptive(
                secondary: Icon(Icons.motion_photos_off_rounded, color: accent),
                title: Text(
                  context.tr('Azaltılmış Hareket', 'Reduced Motion'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  context.tr(
                    'Geçiş animasyonlarını ve görsel efektleri sadeleştirir',
                    'Simplifies transition animations and visual effects',
                  ),
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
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

class _ResetDataSettingsPage extends StatefulWidget {
  const _ResetDataSettingsPage();

  @override
  State<_ResetDataSettingsPage> createState() => _ResetDataSettingsState();
}

class _ResetDataSettingsState extends State<_ResetDataSettingsPage> {
  bool _clearing = false;

  Future<void> _confirmAndReset(
    BuildContext context, {
    required bool hex,
  }) async {
    GameFeedback.button(context);
    final gameName = hex ? 'Hekzagram 3D' : 'Nanogram 3D';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            context.tr('Verileri sıfırla', 'Reset data'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          content: Text(
            context.tr(
              '$gameName için tüm oyuncuların puanları, kupaları ve yarım kalan modelleri silinecek. İlk modelden başlayacaksınız. Bu işlem geri alınamaz.',
              'All scores, trophies and unfinished models for every player in $gameName will be deleted. You will start at the first model. This cannot be undone.',
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                GameFeedback.button(dialogContext);
                Navigator.of(dialogContext).pop(false);
              },
              child: Text(context.tr('İptal', 'Cancel')),
            ),
            TextButton(
              key: const ValueKey('reset_confirm'),
              onPressed: () {
                GameFeedback.button(dialogContext);
                Navigator.of(dialogContext).pop(true);
              },
              child: Text(context.tr('Onayla', 'Confirm')),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted || _clearing) return;

    setState(() => _clearing = true);
    try {
      await GameDataReset.clear(hex: hex);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              '$gameName verileri temizlendi.',
              '$gameName data cleared.',
            ),
          ),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Sıfırlama tamamlanamadı. Tekrar dene.',
              'Reset incomplete. Please try again.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = GameSettingsScope.of(context).accent.color;

    return PopScope(
      canPop: !_clearing,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            context.tr('Tüm verileri sıfırla', 'Reset all data'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: _clearing
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: <Widget>[
                  NeonMenuButton(
                    key: const ValueKey('reset_nano'),
                    label: context.tr(
                      'Nanogram 3D verilerini temizle',
                      'Clear Nanogram 3D data',
                    ),
                    icon: Icons.delete_outline_rounded,
                    highlighted: true,
                    neonColor: accent,
                    onTap: () => _confirmAndReset(context, hex: false),
                  ),
                  const SizedBox(height: 16),
                  NeonMenuButton(
                    key: const ValueKey('reset_hex'),
                    label: context.tr(
                      'Hekzagram 3D verilerini temizle',
                      'Clear Hekzagram 3D data',
                    ),
                    icon: Icons.delete_outline_rounded,
                    highlighted: true,
                    neonColor: accent,
                    onTap: () => _confirmAndReset(context, hex: true),
                  ),
                ],
              ),
      ),
    );
  }
}

class _LanguageSettingsPage extends StatelessWidget {
  const _LanguageSettingsPage();

  @override
  Widget build(BuildContext context) {
    final accent = GameSettingsScope.of(context).accent.color;
    final isEnglish = context.isEnglish;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Dil / Language',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: <Widget>[
          NeonMenuButton(
            key: const ValueKey('language_tr'),
            label: 'Türkçe',
            icon: !isEnglish
                ? Icons.check_circle_rounded
                : Icons.language_rounded,
            highlighted: !isEnglish,
            neonColor: accent,
            onTap: () {
              GameFeedback.button(context);
              GameSettingsScope.controllerOf(context).setEnglish(false);
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: 16),
          NeonMenuButton(
            key: const ValueKey('language_en'),
            label: 'English',
            icon: isEnglish
                ? Icons.check_circle_rounded
                : Icons.language_rounded,
            highlighted: isEnglish,
            neonColor: accent,
            onTap: () {
              GameFeedback.button(context);
              GameSettingsScope.controllerOf(context).setEnglish(true);
              Navigator.of(context).pop();
            },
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
      SnackBar(
        content: Text(
          context.tr(
            'Destek bağlantısı panoya kopyalandı: $_kRepoIssuesUrl',
            'Support link copied to clipboard: $_kRepoIssuesUrl',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = GameSettingsScope.of(context).accent.color;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('Hakkında Yasal ve Destek', 'About, Legal & Support'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: <Widget>[
          _SectionCard(
            title: context.tr('Bilgi ve Yasal', 'Info & Legal'),
            accent: accent,
            children: <Widget>[
              ValueListenableBuilder(
                valueListenable: SampleAds.privacyRequired,
                builder: (context, required, _) => !required
                    ? const SizedBox.shrink()
                    : ListTile(
                        leading: Icon(
                          Icons.privacy_tip_outlined,
                          color: accent,
                        ),
                        title: Text(
                          context.tr('Reklam gizliliği', 'Ad privacy'),
                        ),
                        onTap: () async {
                          final ok = await SampleAds.privacyOptions();
                          if (!ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  context.tr(
                                    'Gizlilik seçenekleri açılamadı.',
                                    'Privacy options unavailable.',
                                  ),
                                ),
                              ),
                            );
                          }
                        },
                      ),
              ),
              ListTile(
                leading: Icon(Icons.gavel_rounded, color: accent),
                title: Text(
                  context.tr('Hakkında ve Yasal', 'About & Legal'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  context.tr(
                    'Gizlilik politikası, kullanım koşulları ve sürüm bilgileri',
                    'Privacy policy, terms of use, and version info',
                  ),
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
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
            title: context.tr(
              'Destek ve Hata Bildirimi',
              'Support & Bug Reports',
            ),
            accent: accent,
            children: <Widget>[
              ListTile(
                leading: Icon(Icons.bug_report_rounded, color: accent),
                title: Text(
                  context.tr(
                    'GitHub Issues ile Destek',
                    'Support via GitHub Issues',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  _kRepoIssuesUrl,
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                trailing: IconButton(
                  tooltip: context.tr('Bağlantıyı Kopyala', 'Copy Link'),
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

  static const List<IconData> _icons = <IconData>[
    Icons.vertical_align_bottom,
    Icons.zoom_out_map,
    Icons.cyclone,
  ];

  @override
  Widget build(BuildContext context) {
    final settings = GameSettingsScope.of(context);
    final accent = settings.accent.color;
    final labels = <String>[
      context.tr('Yukarıdan düşme', 'Drop from above'),
      context.tr('Yerinde büyüme', 'Scale in place'),
      context.tr('Spiral dönüş', 'Spiral spin'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('Blok Animasyonu', 'Block Animation'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: <Widget>[
          for (int i = 0; i < PlacementStyle.values.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            Builder(
              builder: (context) {
                final style = PlacementStyle.values[i];
                final selected = settings.placementStyle == style;
                return NeonMenuButton(
                  label: labels[style.index],
                  icon: selected
                      ? Icons.check_circle_rounded
                      : _icons[style.index],
                  highlighted: selected,
                  neonColor: accent,
                  onTap: () {
                    GameFeedback.button(context);
                    GameSettingsScope.controllerOf(context)
                        .setPlacementStyle(style);
                  },
                );
              },
            ),
          ],
          if (settings.reducedMotion) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                context.tr(
                  'Hareket azaltma açıkken animasyonlar sınırlıdır.',
                  'Animations are limited while reduced motion is on.',
                ),
                style: const TextStyle(color: Colors.white60, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SlotStylePage extends StatelessWidget {
  const _SlotStylePage();

  @override
  Widget build(BuildContext context) {
    final settings = GameSettingsScope.of(context);
    final controller = GameSettingsScope.controllerOf(context);
    final accent = settings.accent.color;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('Boş blok görünümü', 'Empty block style'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: <Widget>[
          for (final hex in [false, true]) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                hex ? 'Hekzagram 3D' : 'Nanogram 3D',
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ),
            for (final shaded in [false, true]) ...[
              _SlotStyleOptionRow(
                buttonKey: ValueKey(
                  hex
                      ? (shaded ? 'hex_board_shaded' : 'hex_board_wire')
                      : (shaded ? 'slots_hex' : 'slots_nano'),
                ),
                label: shaded
                    ? context.tr('Gölgeli yüzeyler', 'Shaded surfaces')
                    : context.tr('Çizgili yüzeyler', 'Lined surfaces'),
                selected:
                    shaded ==
                    (hex ? !settings.hexBoardWire : settings.hexSlots),
                accent: accent,
                hex: shaded,
                onTap: () {
                  GameFeedback.button(context);
                  if (hex) {
                    controller.setHexBoardWire(!shaded);
                  } else {
                    controller.setHexSlots(shaded);
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _SlotStyleOptionRow extends StatelessWidget {
  const _SlotStyleOptionRow({
    required this.buttonKey,
    required this.label,
    required this.selected,
    required this.accent,
    required this.hex,
    required this.onTap,
  });

  final Key buttonKey;
  final String label;
  final bool selected;
  final Color accent;
  final bool hex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: NeonMenuButton(
            key: buttonKey,
            label: label,
            icon: selected
                ? Icons.check_circle_rounded
                : (hex ? Icons.hexagon_outlined : Icons.grid_on_rounded),
            highlighted: selected,
            neonColor: accent,
            onTap: onTap,
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(width: 64, height: 64, child: SlotStyleSample(hex: hex)),
      ],
    );
  }
}
