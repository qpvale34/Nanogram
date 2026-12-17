import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../free/blueprints.dart';
import '../free/free_store.dart';
import '../l10n/language.dart';
import '../models/nonogram_puzzle.dart';
import '../services/game_feedback.dart';
import '../services/score_trash.dart';
import '../widgets/score_card.dart';

const _cyan = Color(0xff53dff6);
const _red = Color(0xffff96a0);
const _background = Color(0xff03111d);
final _titles = {
  for (final p in kBuiltInPuzzles) 'record:${p.id}': p.title,
  for (final p in blueprints) 'hex_record:${p.id}': p.title,
};

class _Score {
  _Score(this.key, this.points);
  final String key;
  final int points;
  late final parts = key.split(':');
  String get player => parts[1];
  String get id => parts[2];
  bool get hex => parts.first == 'hex_record';
  String get title => _titles['${parts.first}:$id'] ?? id;
}

Future<List<_Score>> _records() async {
  await FreeStore.flushAll();
  final prefs = await SharedPreferences.getInstance();
  final scores = <_Score>[];
  for (final key in prefs.getKeys()) {
    if (!(key.startsWith('record:') || key.startsWith('hex_record:')) ||
        key.split(':').length != 3) {
      continue;
    }
    if (prefs.get(key) case int value) scores.add(_Score(key, value));
  }
  return scores..sort((a, b) {
    final order = b.points.compareTo(a.points);
    return order != 0 ? order : a.key.compareTo(b.key);
  });
}

void _notify(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});
  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  Future<List<_Score>> _scores = _records();
  final _expanded = <bool>{};
  bool _busy = false;

  void _reload() {
    final scores = _records();
    setState(() {
      _scores = scores;
    });
  }

  Future<void> _trash() async {
    GameFeedback.button(context);
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const _TrashScreen()));
    if (mounted) _reload();
  }

  Future<void> _delete(_Score entry) async {
    if (_busy) return;
    _busy = true;
    GameFeedback.button(context);
    try {
      await ScoreTrash.move(entry.key);
      if (!mounted) return;
      _reload();
      _notify(
        context,
        context.tr(
          'Skor çöp kutusuna taşındı. 30 gün içinde geri alabilirsin.',
          'Score moved to Trash. Restore it within 30 days.',
        ),
      );
    } catch (_) {
      if (mounted) {
        _notify(
          context,
          context.tr('Skor silinemedi.', 'Could not delete score.'),
        );
      }
    } finally {
      _busy = false;
    }
  }

  void _preview(_Score entry) {
    GameFeedback.button(context);
    final title = context.localized(entry.title);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ScorePreview(
          player: entry.player,
          score: entry.points,
          hex: entry.hex,
          modelId: entry.id,
          title: title,
        ),
      ),
    );
  }

  Widget _board(List<_Score> entries, bool hex) {
    if (entries.isEmpty) {
      return _Empty(
        icon: Icons.emoji_events_outlined,
        message: context.tr('Henüz kayıtlı skor yok', 'No saved scores yet'),
      );
    }
    final more = entries.length > 10 && !_expanded.contains(hex);
    return ListView.separated(
      key: PageStorageKey(hex),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      itemCount: more ? 11 : entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        if (more && i == 10) {
          return TextButton(
            onPressed: () => setState(() => _expanded.add(hex)),
            child: Text(context.tr('Tüm skorları göster', 'Show all scores')),
          );
        }
        final item = entries[i];
        return _ScoreRow(
          item: item,
          rank: i + 1,
          actions: [
            IconButton(
              key: ValueKey('share_${item.key}'),
              icon: const Icon(Icons.share_rounded),
              tooltip: context.tr('Skorunu paylaş', 'Share your score'),
              color: _cyan,
              onPressed: () => _preview(item),
            ),
            IconButton(
              key: ValueKey('delete_${item.key}'),
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: context.tr('Çöp kutusuna taşı', 'Move to Trash'),
              color: _red,
              onPressed: () => _delete(item),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            context.tr('LİDERLİK TABLOSU', 'LEADERBOARD'),
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
        actions: [
          IconButton(
            key: const ValueKey('score_trash'),
            onPressed: _trash,
            tooltip: context.tr('Çöp kutusu', 'Trash'),
            icon: const Icon(Icons.delete_sweep_outlined, color: _cyan),
          ),
        ],
        bottom: const TabBar(
          indicatorColor: _cyan,
          labelColor: Colors.white,
          unselectedLabelColor: Color(0xff8ab4c9),
          tabs: [
            Tab(text: 'Nanogram 3D'),
            Tab(text: 'Hekzagram 3D'),
          ],
        ),
      ),
      body: SafeArea(
        child: FutureBuilder<List<_Score>>(
          future: _scores,
          builder: (context, snapshot) {
            if (snapshot.hasError) return _Retry(onTap: _reload);
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return TabBarView(
              children: [
                for (final hex in [false, true])
                  _board(
                    snapshot.requireData
                        .where((entry) => entry.hex == hex)
                        .toList(),
                    hex,
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _TrashScreen extends StatefulWidget {
  const _TrashScreen();
  @override
  State<_TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<_TrashScreen> {
  late Future<List<DeletedScore>> _items = _load();
  Timer? _expiry;
  bool _busy = false;

  Future<List<DeletedScore>> _load() async {
    final items = await ScoreTrash.list();
    if (mounted && items.isNotEmpty) {
      _expiry?.cancel();
      _expiry = Timer(items.last.expiresAt.difference(DateTime.now()), _reload);
    }
    return items;
  }

  void _reload() {
    _expiry?.cancel();
    if (!mounted) return;
    final items = _load();
    setState(() {
      _items = items;
    });
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }

  Future<void> _change(DeletedScore deleted, {required bool purge}) async {
    if (_busy) return;
    _busy = true;
    GameFeedback.button(context);
    try {
      if (purge) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xff0b2436),
            title: Text(
              context.tr('Kalıcı olarak sil?', 'Delete permanently?'),
            ),
            content: Text(
              context.tr(
                'Bu skoru geri alamazsın.',
                'You cannot recover this score.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(context.tr('Vazgeç', 'Cancel')),
              ),
              FilledButton(
                key: const ValueKey('purge_confirm'),
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: _red,
                  foregroundColor: _background,
                ),
                child: Text(context.tr('Kalıcı olarak sil', 'Delete forever')),
              ),
            ],
          ),
        );
        if (ok != true || !mounted) return;
        await ScoreTrash.purge(deleted);
      } else {
        await ScoreTrash.restore(deleted);
      }
      if (mounted) {
        _notify(
          context,
          purge
              ? context.tr(
                  'Skor kalıcı olarak silindi.',
                  'Score permanently deleted.',
                )
              : context.tr(
                  'Geri alındı. En yüksek skor korundu.',
                  'Restored. The higher score was kept.',
                ),
        );
      }
    } catch (_) {
      if (mounted) {
        _notify(
          context,
          context.tr('İşlem tamamlanamadı.', 'Could not complete the action.'),
        );
      }
    } finally {
      _busy = false;
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _background,
    appBar: AppBar(title: Text(context.tr('Çöp kutusu', 'Trash'))),
    body: SafeArea(
      child: FutureBuilder<List<DeletedScore>>(
        future: _items,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _Retry(onTap: _reload);
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.requireData;
          if (items.isEmpty) {
            return _Empty(
              icon: Icons.delete_outline_rounded,
              message: context.tr('Çöp kutusu boş', 'Trash is empty'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: items.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              if (i == 0) {
                return Text(
                  context.tr(
                    'Silinen skorlar 30 gün saklanır. Geri alırken aynı modeldeki yüksek puan korunur.',
                    'Deleted scores are kept for 30 days. Restoring keeps the higher score for that model.',
                  ),
                  style: const TextStyle(color: Color(0xffb1d9eb)),
                );
              }
              final entry = items[i - 1];
              final item = _Score(entry.key, entry.score);
              final expiry = entry.expiresAt.toLocal();
              final date = MaterialLocalizations.of(context)
                  .formatShortDate(expiry);
              return _ScoreRow(
                key: ValueKey((entry.key, entry.deletedAt)),
                item: item,
                note:
                    '${item.hex ? "Hekzagram 3D" : "Nanogram 3D"}   ·   ${context.tr("Son gün", "Expires")} $date',
                actions: [
                  IconButton(
                    key: ValueKey('restore_${item.key}'),
                    onPressed: () => _change(entry, purge: false),
                    icon: const Icon(Icons.restore_rounded, color: _cyan),
                    tooltip: context.tr('Geri al', 'Restore'),
                  ),
                  IconButton(
                    key: ValueKey('purge_${item.key}'),
                    onPressed: () => _change(entry, purge: true),
                    icon: const Icon(
                      Icons.delete_forever_outlined,
                      color: _red,
                    ),
                    tooltip: context.tr('Kalıcı olarak sil', 'Delete forever'),
                  ),
                ],
              );
            },
          );
        },
      ),
    ),
  );
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    super.key,
    required this.item,
    required this.actions,
    this.rank,
    this.note,
  });
  final _Score item;
  final List<Widget> actions;
  final int? rank;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final gold = rank != null && rank! <= 3;
    final tint = gold ? const Color(0xffffd379) : _cyan;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 2, 10),
      decoration: BoxDecoration(
        color: const Color(0xff0a2132),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tint.withValues(alpha: gold ? .55 : .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (rank != null) ...[
                CircleAvatar(
                  radius: 15,
                  backgroundColor: tint.withValues(alpha: .12),
                  foregroundColor: tint,
                  child: FittedBox(
                    child: Text(
                      '$rank',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            alignment: Alignment.centerLeft,
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.player,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${item.points}',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: tint,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.localized(item.title),
                      style: const TextStyle(
                        color: Color(0xffa1cde2),
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              ...actions,
            ],
          ),
          if (note != null)
            Text(note!, style: const TextStyle(color: _cyan, fontSize: 12)),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.message});
  final IconData icon;
  final String message;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _cyan, size: 50),
        const SizedBox(height: 12),
        Text(message),
      ],
    ),
  );
}

class _Retry extends StatelessWidget {
  const _Retry({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(
      onPressed: onTap,
      child: Text(context.tr('Tekrar dene', 'Retry')),
    ),
  );
}
