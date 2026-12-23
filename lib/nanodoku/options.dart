import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../settings/game_settings.dart';
import 'award.dart';
import 'campaign.dart';
import 'league.dart';
import 'parlor.dart';

import 'screen.dart';
import 'sharing.dart';
import 'standings.dart';

String _nameKey(Campaign save) => 'nanodoku_league:showName:${save.key}';
const _regionNumbersKey = 'nano_region_numbers';
bool showPlayerName(Campaign save) =>
    save.prefs.getBool(_nameKey(save)) ?? true;
bool showRegionNumbers(Campaign save) =>
    save.prefs.getBool(_regionNumbersKey) ?? false;
String playerPrefix(Campaign save) =>
    showPlayerName(save) && save.displayName.isNotEmpty
    ? '${save.displayName} · '
    : '';

Future<bool> showNanoOptions(
  BuildContext context,
  Campaign save, {
  bool playing = false,
}) async {
  return await Navigator.push<bool>(
        context,
        MaterialPageRoute<bool>(builder: (_) => _Options(save, playing)),
      ) ??
      false;
}

class _Options extends StatefulWidget {
  const _Options(this.save, this.playing);
  final Campaign save;
  final bool playing;
  @override
  State<_Options> createState() => _OptionsState();
}

class _OptionsState extends State<_Options> {
  late Campaign save = widget.save;
  bool deleting = false;

  Future<void> _deletePlayer() async {
    final target = save;
    final name = target.label(context);
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(context.tr('$name silinsin mi?', 'Delete $name?')),
        content: Text(
          context.tr(
            'Bu cihazdaki profil, puan, bölümler, rozetler ve test alımları kalıcı olarak silinecek. Diğer oyuncular ve Google Play alımları korunacak.',
            'This permanently deletes the local profile, score, progress, badges and test purchases. Other players and Google Play purchases are kept.',
          ),
        ),
        actions: [
          TextButton(
            key: const ValueKey('nano_cancel_delete'),
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(context.tr('Vazgeç', 'Cancel')),
          ),
          FilledButton(
            key: const ValueKey('nano_confirm_delete'),
            style: FilledButton.styleFrom(
              backgroundColor: berry,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(context.tr('Oyuncuyu sil', 'Delete player')),
          ),
        ],
      ),
    );
    if (!mounted || accepted != true) return;
    setState(() => deleting = true);
    try {
      await League(target).deletePlayer();
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Silme tamamlanamadı. Tekrar dene.',
              'Deletion incomplete. Please retry.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _visit(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) setState(() => save = Campaign(save.prefs));
  }

  Future<void> _edit() async {
    final named = save.displayName.isNotEmpty;
    final changed = await requestPlayer(
      context,
      League(save),
      first: !named,
      rename: named,
    );
    if (mounted && changed) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = GameSettingsScope.of(context);
    final c = GameSettingsScope.controllerOf(context);
    final league = League(save);
    final rank = league.rank(save.player);

    final tr = context.tr;
    if (deleting) {
      return const PopScope(
        canPop: false,
        child: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    return Theme(
      data: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: berry,
          primary: berry,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: cream,
        appBarTheme: const AppBarTheme(
          backgroundColor: cream,
          surfaceTintColor: Colors.transparent,
          foregroundColor: cocoa,
          centerTitle: true,
        ),
        listTileTheme: const ListTileThemeData(
          iconColor: berry,
          textColor: cocoa,
          titleTextStyle: TextStyle(
            fontFamily: 'Roboto',
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: cocoa,
          ),
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            tr('Ayarlar', 'Settings'),
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _section(tr('Oyuncu profili', 'Player profile'), [
                      PlayerCard(
                        save,
                        key: const ValueKey('nano_edit_player'),
                        onTap: _edit,
                        edit: true,
                      ),
                      _link(
                        'nano_share_score',
                        Icons.ios_share_rounded,
                        tr('Puanımı paylaş', 'Share my score'),
                        () => AwardPage.open(context, save),
                        detail: '${league.points}',
                      ),
                      if (!widget.playing)
                        _link(
                          'nano_switch_player',
                          Icons.groups_rounded,
                          tr('Oyuncular ve sıralama', 'Players & ranking'),
                          () => _visit(Standings(league)),
                          detail: '#$rank',
                        ),
                      _toggle(
                        Icons.badge_rounded,
                        tr('Oyunda adımı göster', 'Show my name in game'),
                        showPlayerName(save),
                        (v) {
                          save.prefs.setBool(_nameKey(save), v);
                          setState(() {});
                        },
                        key: const ValueKey('nano_show_name'),
                      ),
                    ]),
                    _section(tr('Oyun', 'Game'), [
                      _link(
                        'nano_tutorial',
                        Icons.school_rounded,
                        tr('Nasıl oynanır?', 'How to play'),
                        () => _visit(const NanoTutorial()),
                      ),

                      _toggle(
                        Icons.vibration_rounded,
                        tr('Titreşim', 'Vibration'),
                        s.hapticsEnabled && s.menuHapticsEnabled,
                        (v) {
                          c.setMenuHapticsEnabled(v);
                          c.setHapticsEnabled(v);
                        },
                      ),
                      _toggle(
                        Icons.animation_rounded,
                        tr('Hareketi azalt', 'Reduce motion'),
                        s.reducedMotion,
                        c.setReducedMotion,
                      ),
                      _toggle(
                        Icons.pin_rounded,
                        tr('Bölge numaraları', 'Region numbers'),
                        showRegionNumbers(save),
                        (v) async {
                          await save.prefs.setBool(_regionNumbersKey, v);
                          if (mounted) setState(() {});
                        },
                        key: const ValueKey('nano_region_numbers'),
                        subtitle: tr(
                          'Aynı renkteki karelerde aynı sayı görünür.',
                          'Tiles of the same color show the same number.',
                        ),
                      ),
                      _toggle(
                        Icons.language_rounded,
                        tr('İngilizce', 'English'),
                        s.english,
                        c.setEnglish,
                      ),
                    ]),
                    _section(tr('Ses', 'Audio'), [
                      _slider(
                        tr('Efektler', 'Effects'),
                        s.effectsVolume,
                        c.setEffectsVolume,
                      ),
                      _slider(
                        tr('Menü müziği', 'Menu music'),
                        s.menuMusicVolume,
                        c.setMenuMusicVolume,
                      ),
                      _slider(
                        tr('Oyun müziği', 'Game music'),
                        s.musicVolume,
                        c.setMusicVolume,
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Material(
                      color: const Color(0xffffe4cf),
                      borderRadius: BorderRadius.circular(20),
                      child: _link(
                        'nano_share_game',
                        Icons.share_rounded,
                        tr('Uygulamayı paylaş', 'Share app'),
                        () => shareGame(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      key: const ValueKey('nano_delete_player'),
                      onPressed: _deletePlayer,
                      icon: const Icon(Icons.person_remove_outlined),
                      label: Text(tr('Oyuncuyu sil', 'Delete player')),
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

  Widget _section(String title, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Text(
          title,
          style: const TextStyle(
            color: Color(0xff935b55),
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
        ),
      ),
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (i, item) in children.indexed) ...[
              if (i > 0)
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: Color(0xfff4eae4),
                ),
              item,
            ],
          ],
        ),
      ),
    ],
  );

  Widget _link(
    String key,
    IconData icon,
    String label,
    VoidCallback action, {
    String? detail,
  }) => ListTile(
    key: ValueKey(key),
    leading: Icon(icon),
    title: Text(label),
    onTap: action,
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (detail != null)
          Text(
            detail,
            style: const TextStyle(color: berry, fontWeight: FontWeight.bold),
          ),
        const Icon(Icons.chevron_right_rounded),
      ],
    ),
  );
  Widget _toggle(
    IconData icon,
    String label,
    bool value,
    ValueChanged<bool> onChanged, {
    Key? key,
    String? subtitle,
  }) => SwitchListTile(
    key: key,
    secondary: Icon(icon, color: berry),
    title: Text(label),
    subtitle: subtitle == null ? null : Text(subtitle),
    value: value,
    onChanged: onChanged,
  );
  Widget _slider(String label, double value, ValueChanged<double> onChanged) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(
                label,
                style: const TextStyle(
                  color: cocoa,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: Slider(
                semanticFormatterCallback: (v) => '${(v * 100).round()}%',
                value: value,
                onChanged: onChanged,
              ),
            ),
            Text(
              '${(value * 100).round()}%',
              style: const TextStyle(color: berry, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
}
