import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../services/game_audio.dart';
import 'campaign.dart';
import 'cat.dart';
import 'league.dart';
import 'award.dart';
import 'motion.dart';
import 'quests.dart';

const _gold = Color(0xffffd787);
const _mint = Color(0xff78e9d7);

Future<bool> requestPlayer(
  BuildContext context,
  League league, {
  bool first = false,
}) async {
  String name = '';
  String? error;
  final created = await showDialog<bool>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, refresh) {
        void submit() {
          if (!league.add(name, nameGuest: first)) {
            refresh(
              () => error = context.tr(
                'Benzersiz bir ad gir.',
                'Choose a unique name.',
              ),
            );
            return;
          }
          Navigator.pop(dialog, true);
        }

        return AlertDialog(
          title: Text(
            first
                ? context.tr('Adın ne?', 'What’s your name?')
                : context.tr('Yeni oyuncu', 'New player'),
          ),
          scrollable: true,
          content: TextField(
            autofocus: true,
            key: ValueKey(first ? 'nano_name' : 'league_name'),
            maxLength: 16,
            onChanged: (v) => name = v,
            onSubmitted: (_) => submit(),
            decoration: InputDecoration(
              hintText: context.tr('Oyuncu adı', 'Player name'),
              helperText: context.tr(
                'Bu ad skor kartında görünür.',
                'Shown on your scorecard.',
              ),
              helperMaxLines: 2,
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(context.tr('Vazgeç', 'Cancel')),
            ),
            FilledButton(
              key: ValueKey(first ? 'nano_confirm_name' : 'league_start'),
              onPressed: submit,
              child: Text(context.tr('Başla', 'Start')),
            ),
          ],
        );
      },
    ),
  );
  return created == true;
}

class Standings extends StatefulWidget {
  const Standings(this.league, {super.key});
  final League league;
  @override
  State<Standings> createState() => _StandingsState();
}

class _StandingsState extends State<Standings> {
  League get league => widget.league;
  Future<void> _create(BuildContext context) async {
    final created = await requestPlayer(context, league);
    if (created == true && context.mounted) {
      GameAudio.play('nano_prize');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totals = league.scores;
    final players = League.sorted(totals);
    final active = league.save.player;
    final pts = totals[active]!;
    final above = players.where((id) => totals[id]! > pts).toList();
    return Scaffold(
      backgroundColor: const Color(0xff071524),
      appBar: AppBar(
        title: Text(context.tr('Cihaz sıralaması', 'Device leaderboard')),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      colors: [Color(0xff224455), Color(0xff202b49)],
                    ),
                  ),
                  child: Column(
                    children: [
                      const Reaction(
                        Beat.reward,
                        child: Icon(
                          Icons.emoji_events_rounded,
                          color: _gold,
                          size: 56,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '#${above.length + 1}  ·  ${league.save.label(context)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        context.tr('$pts puan', '$pts pts'),
                        style: const TextStyle(
                          color: _gold,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        above.isEmpty
                            ? context.tr(
                                'Her bölümde 3 yıldızı hedefle.',
                                'Aim for 3 stars on every level.',
                              )
                            : context.tr(
                                'Üst sırayla fark ${totals[above.last]! - pts} puan',
                                '${totals[above.last]! - pts} points to the next rank',
                              ),
                        textAlign: TextAlign.center,
                      ),
                      ScoreActions(
                        league,
                        onClear: () {
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    context.tr(
                      'Her yıldız 100 puan. Bölümü tekrar oynarsan yalnızca yeni yıldızlar sayılır. Günün bulmacası 150 puan kazandırır.',
                      'Each star is worth 100 points. Replays only count new stars. The daily puzzle earns 150 points.',
                    ),
                    style: const TextStyle(color: Colors.white70, height: 1.45),
                  ),
                ),
                for (final id in players)
                  Builder(
                    builder: (_) {
                      final save = Campaign.forPlayer(league.save.prefs, id);
                      final journal = CatJournal(save);
                      final level = save.unlocked;
                      final rank =
                          players.indexWhere(
                            (other) => totals[other] == totals[id],
                          ) +
                          1;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: id == active
                              ? const Color(0xff174243)
                              : const Color(0xff152c42),
                          borderRadius: BorderRadius.circular(18),
                          child: ListTile(
                            key: ValueKey('league_player_$id'),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            leading: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '#$rank',
                                  style: TextStyle(
                                    color: rank == 1 ? _gold : Colors.white70,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Tabby(
                                  size: 38,
                                  index:
                                      journal.favorite ??
                                      Island.of(level).index,
                                  charm: journal.charm,
                                  wings: journal.wings,
                                ),
                              ],
                            ),
                            title: Text(
                              save.label(context),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              context.tr('Bölüm $level', 'Level $level'),
                            ),
                            trailing: Text(
                              '${totals[id]}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: _gold,
                              ),
                            ),
                            onTap: () {
                              league.select(id);
                              GameAudio.play('nano_tap');
                              Navigator.pop(context);
                            },
                          ),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const ValueKey('league_add'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _mint,
                    foregroundColor: const Color(0xff071524),
                  ),
                  onPressed: () => _create(context),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: Text(context.tr('Oyuncu ekle', 'Add player')),
                ),
                const SizedBox(height: 10),
                Text(
                  context.tr(
                    'Profil değiştirmek için adına dokun. Kayıtlar bu cihazda ayrı tutulur.',
                    'Tap a name to switch. Profiles are saved separately on this device.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white60),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
