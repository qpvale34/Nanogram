import 'package:flutter/material.dart';

import '../l10n/language.dart';
import 'campaign.dart';

class NanoRecords {
  NanoRecords(this.save);

  final Campaign save;

  String get _prefix => 'nanodoku_records:${save.key}:';
  String _bestKey(int level) => '${_prefix}best:$level';
  String get _streakKey => '${_prefix}daily_streak';
  String get _bestStreakKey => '${_prefix}best_streak';
  String get _lastDailyKey => '${_prefix}last_daily';

  int? best(int level) => save.prefs.getInt(_bestKey(level));

  int get bestStreak => save.prefs.getInt(_bestStreakKey) ?? 0;

  void win({required int level, required int seconds, int? daily}) {
    if (daily != null) {
      final last = save.prefs.getInt(_lastDailyKey);
      if (last == daily) return;

      final prevStreak = save.prefs.getInt(_streakKey) ?? 0;
      final nextStreak = (last != null && _isYesterday(last, daily))
          ? prevStreak + 1
          : 1;

      save.prefs.setInt(_lastDailyKey, daily);
      save.prefs.setInt(_streakKey, nextStreak);
      if (nextStreak > bestStreak) {
        save.prefs.setInt(_bestStreakKey, nextStreak);
      }
      return;
    }

    if (seconds < 0) return;
    final current = best(level);
    if (current == null || seconds < current) {
      save.prefs.setInt(_bestKey(level), seconds);
    }
  }

  int streak(int today) {
    final last = save.prefs.getInt(_lastDailyKey);
    final current = save.prefs.getInt(_streakKey) ?? 0;
    if (last == null || current <= 0) return 0;
    if (last == today || _isYesterday(last, today)) return current;
    return 0;
  }

  static bool _isYesterday(int prev, int today) {
    final y = today ~/ 10000;
    final m = (today % 10000) ~/ 100;
    final d = today % 100;
    final yesterday = DateTime.utc(y, m, d).subtract(const Duration(days: 1));
    final expected =
        yesterday.year * 10000 + yesterday.month * 100 + yesterday.day;
    return prev == expected;
  }
}

void showNanoRecords(BuildContext context, Campaign save) {
  final records = NanoRecords(save);
  final today = Campaign.day(DateTime.now());
  final currentStreak = records.streak(today);
  final bestStreak = records.bestStreak;
  final unlocked = save.unlocked.clamp(1, 48);

  int totalStars = 0;
  final bestEntries = <MapEntry<int, int>>[];
  int? fastestTime;
  for (int lvl = 1; lvl <= 48; lvl++) {
    totalStars += save.stars(lvl);
    final b = records.best(lvl);
    if (b != null) {
      bestEntries.add(MapEntry(lvl, b));
      if (fastestTime == null || b < fastestTime) {
        fastestTime = b;
      }
    }
  }

  final badges = <_BadgeInfo>[
    _BadgeInfo(
      icon: Icons.flag_rounded,
      color: const Color(0xff6ce8d2),
      unlocked: unlocked > 1 || bestEntries.isNotEmpty,
      title: context.tr('İlk Zafer', 'First Win'),
      subtitle: context.tr('Bir bölüm tamamla', 'Complete a level'),
    ),
    _BadgeInfo(
      icon: Icons.local_fire_department_rounded,
      color: const Color(0xffffae70),
      unlocked: bestStreak >= 3,
      title: context.tr('3 Günlük Seri', '3-Day Streak'),
      subtitle: context.tr(
        '3 gün üst üste günlük bulmacayı çöz',
        '3 daily wins in a row',
      ),
    ),
    _BadgeInfo(
      icon: Icons.whatshot_rounded,
      color: const Color(0xffff6b8b),
      unlocked: bestStreak >= 7,
      title: context.tr('7 Günlük Seri', '7-Day Streak'),
      subtitle: context.tr(
        '7 gün üst üste günlük bulmacayı çöz',
        '7 daily wins in a row',
      ),
    ),
    _BadgeInfo(
      icon: Icons.star_rounded,
      color: const Color(0xffffcf75),
      unlocked: totalStars >= 30,
      title: context.tr('Yıldız Avcısı', 'Star Hunter'),
      subtitle: context.tr('30 yıldız topla', 'Collect 30 stars'),
    ),
    _BadgeInfo(
      icon: Icons.bolt_rounded,
      color: const Color(0xff79caff),
      unlocked: fastestTime != null && fastestTime <= 60,
      title: context.tr('Hız Ustası', 'Speedster'),
      subtitle: context.tr(
        '60 saniyede veya daha hızlı bitir',
        'Finish in 60s or less',
      ),
    ),
    _BadgeInfo(
      icon: Icons.emoji_events_rounded,
      color: const Color(0xffbda2ff),
      unlocked: unlocked >= 48 && save.stars(48) > 0,
      title: context.tr('Ada Fatihi', 'Island Master'),
      subtitle: context.tr('Tüm 48 bölümü bitir', 'Complete all 48 levels'),
    ),
  ];

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: const Color(0xff0d182d),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(
                Icons.leaderboard_rounded,
                color: Color(0xffffcf75),
                size: 26,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ctx.tr('Kayıtlar ve Rozetler', 'Records & Badges'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white70),
                tooltip: ctx.tr('Kapat', 'Close'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.explore_rounded,
                  color: const Color(0xff6ce8d2),
                  label: ctx.tr('Seviye', 'Unlocked'),
                  value: '$unlocked / 48',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  icon: Icons.star_rounded,
                  color: const Color(0xffffcf75),
                  label: ctx.tr('Yıldızlar', 'Stars'),
                  value: '$totalStars / 144',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.local_fire_department_rounded,
                  color: const Color(0xffffae70),
                  label: ctx.tr('Günlük Seri', 'Daily Streak'),
                  value: '$currentStreak',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  icon: Icons.workspace_premium_rounded,
                  color: const Color(0xffbda2ff),
                  label: ctx.tr('En İyi Seri', 'Best Streak'),
                  value: '$bestStreak',
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            ctx.tr('Rozetler', 'Badges'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [for (final badge in badges) _BadgeTile(badge: badge)],
          ),
          const SizedBox(height: 22),
          Text(
            ctx.tr('En İyi Süreler', 'Personal Best Times'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          if (bestEntries.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xff14223d),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                ctx.tr(
                  'Henüz tamamlanan bölüm yok.',
                  'No completed levels yet.',
                ),
                style: const TextStyle(color: Colors.white60, fontSize: 14),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: const Color(0xff14223d),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < bestEntries.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: Colors.white10),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Text(
                            ctx.tr(
                              'Bölüm ${bestEntries[i].key}',
                              'Level ${bestEntries[i].key}',
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          StarRating(
                            stars: save.stars(bestEntries[i].key),
                            size: 16,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _formatDuration(bestEntries[i].value),
                            style: const TextStyle(
                              color: Color(0xff6ce8d2),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

String _formatDuration(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xff14223d),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeInfo {
  const _BadgeInfo({
    required this.icon,
    required this.color,
    required this.unlocked,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final bool unlocked;
  final String title;
  final String subtitle;
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge});

  final _BadgeInfo badge;

  @override
  Widget build(BuildContext context) {
    final bg = badge.unlocked
        ? badge.color.withValues(alpha: 0.14)
        : const Color(0xff14223d);
    final border = badge.unlocked
        ? badge.color.withValues(alpha: 0.5)
        : Colors.white12;
    return Container(
      width: 156,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            badge.icon,
            color: badge.unlocked ? badge.color : Colors.white24,
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            badge.title,
            style: TextStyle(
              color: badge.unlocked ? Colors.white : Colors.white38,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            badge.subtitle,
            style: TextStyle(
              color: badge.unlocked ? Colors.white70 : Colors.white24,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
