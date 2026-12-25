import 'package:flutter/material.dart';

import '../l10n/language.dart';
import 'award.dart';
import 'campaign.dart';
import 'quests.dart';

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

  int get badgeTotal => 10;
  int get perfectLevels =>
      [for (var i = 1; i <= 48; i++) save.stars(i)].where((n) => n == 3).length;

  int get badgeCount {
    final best = bestStreak;
    final unlocked = save.unlocked.clamp(1, 49);
    final totalStars = save.campaignStars;
    int? fastestTime;
    for (var lvl = 1; lvl <= 48; lvl++) {
      final t = this.best(lvl);
      if (t != null && (fastestTime == null || t < fastestTime)) {
        fastestTime = t;
      }
    }
    var count = 0;
    if (unlocked > 1 || fastestTime != null) count++;
    if (best >= 1) count++;
    if (perfectLevels >= 6) count++;
    if (CatJournal(save).yarn >= 12) count++;
    if (unlocked > 27) count++;
    if (best >= 3) count++;
    if (best >= 7) count++;
    if (totalStars >= 30) count++;
    if (fastestTime != null && fastestTime <= 60) count++;
    if (unlocked > 48) count++;
    return count;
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

Future<void> showNanoRecords(BuildContext context, Campaign save) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: const Color(0xff101826),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.48,
      maxChildSize: 0.94,
      builder: (context, controller) =>
          _NanoRecordsSheet(save: save, controller: controller),
    ),
  );
}

enum _TimeSort { level, fastest }

enum _TimeFilter { all, threeStars, underMinute }

class _NanoRecordsSheet extends StatefulWidget {
  const _NanoRecordsSheet({required this.save, required this.controller});

  final Campaign save;
  final ScrollController controller;

  @override
  State<_NanoRecordsSheet> createState() => _NanoRecordsSheetState();
}

class _NanoRecordsSheetState extends State<_NanoRecordsSheet> {
  int? _selectedBadge;
  _TimeSort _sort = _TimeSort.level;
  _TimeFilter _filter = _TimeFilter.all;

  @override
  Widget build(BuildContext context) {
    final save = widget.save;
    final records = NanoRecords(save);
    final journal = CatJournal(save);
    final today = Campaign.day(DateTime.now());
    final currentStreak = records.streak(today);
    final bestStreak = records.bestStreak;
    final unlocked = save.unlocked.clamp(1, 49);
    final completedLevels = (unlocked - 1).clamp(0, 48);
    final totalStars = save.campaignStars;
    final trophyUnlocked = unlocked > 48;

    final bestEntries = <MapEntry<int, int>>[];
    int? fastestTime;
    for (var lvl = 1; lvl <= 48; lvl++) {
      final b = records.best(lvl);
      if (b != null) {
        bestEntries.add(MapEntry(lvl, b));
        if (fastestTime == null || b < fastestTime) fastestTime = b;
      }
    }

    final perfect = records.perfectLevels;
    final badges = [
      _BadgeInfo(
        icon: Icons.flag_rounded,
        color: const Color(0xff6ce8d2),
        unlocked: unlocked > 1 || bestEntries.isNotEmpty,
        title: context.tr('İlk Zafer', 'First Win'),
        subtitle: context.tr('Bir bölüm tamamla', 'Complete a level'),
        progress: (unlocked > 1 || bestEntries.isNotEmpty) ? 1.0 : 0.0,
        progressLabel:
            '${(unlocked > 1 || bestEntries.isNotEmpty) ? 1 : 0} / 1',
      ),
      _BadgeInfo(
        icon: Icons.local_fire_department_rounded,
        color: const Color(0xffffae70),
        unlocked: bestStreak >= 1,
        title: context.tr('Günlük Kedi', 'Daily Cat'),
        subtitle: context.tr('Bir günlük bulmaca çöz', 'Solve a daily puzzle'),
        progress: bestStreak >= 1 ? 1.0 : 0.0,
        progressLabel: '${bestStreak.clamp(0, 1)} / 1',
      ),
      _BadgeInfo(
        icon: Icons.whatshot_rounded,
        color: const Color(0xffff6b8b),
        unlocked: bestStreak >= 3,
        title: context.tr('3 Günlük Seri', '3-Day Streak'),
        subtitle: context.tr(
          '3 gün üst üste günlük bulmacayı çöz',
          '3 daily wins in a row',
        ),
        progress: (bestStreak / 3).clamp(0.0, 1.0),
        progressLabel: '${bestStreak.clamp(0, 3)} / 3',
      ),
      _BadgeInfo(
        icon: Icons.whatshot_rounded,
        color: const Color(0xffffcf75),
        unlocked: bestStreak >= 7,
        title: context.tr('7 Günlük Seri', '7-Day Streak'),
        subtitle: context.tr(
          '7 gün üst üste günlük bulmacayı çöz',
          '7 daily wins in a row',
        ),
        progress: (bestStreak / 7).clamp(0.0, 1.0),
        progressLabel: '${bestStreak.clamp(0, 7)} / 7',
      ),
      _BadgeInfo(
        icon: Icons.star_rounded,
        color: const Color(0xffffcf75),
        unlocked: totalStars >= 30,
        title: context.tr('Yıldız Avcısı', 'Star Hunter'),
        subtitle: context.tr('30 yıldız topla', 'Collect 30 stars'),
        progress: (totalStars / 30).clamp(0.0, 1.0),
        progressLabel: '${totalStars.clamp(0, 30)} / 30',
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
        progress: fastestTime == null
            ? 0.0
            : fastestTime <= 60
            ? 1.0
            : (60 / fastestTime).clamp(0.0, 0.99),
        progressLabel: fastestTime == null
            ? context.tr('Henüz yok', 'No time yet')
            : _formatDuration(fastestTime),
      ),
      _BadgeInfo(
        icon: Icons.auto_awesome_rounded,
        color: const Color(0xffffdf8e),
        unlocked: perfect >= 6,
        title: context.tr('Kusursuz Altılı', 'Perfect Six'),
        subtitle: context.tr(
          '6 bölümde üç yıldız kazan',
          'Earn 3 stars in 6 levels',
        ),
        progress: (perfect / 6).clamp(0.0, 1.0),
        progressLabel: '${perfect.clamp(0, 6)} / 6',
      ),
      _BadgeInfo(
        icon: Icons.pets_rounded,
        color: const Color(0xff85e7ce),
        unlocked: journal.yarn >= 12,
        title: context.tr('Yumak Ustası', 'Yarn Master'),
        subtitle: context.tr('12 yumak topla', 'Collect 12 yarn'),
        progress: (journal.yarn / 12).clamp(0.0, 1.0),
        progressLabel: '${journal.yarn.clamp(0, 12)} / 12',
      ),
      _BadgeInfo(
        icon: Icons.nightlight_round,
        color: const Color(0xffcdbaff),
        unlocked: unlocked > 27,
        title: context.tr('Ay Yolcusu', 'Moon Walker'),
        subtitle: context.tr('Ay Kulesi’ne ulaş', 'Reach the Moon Tower'),
        progress: (completedLevels / 27).clamp(0.0, 1.0),
        progressLabel: '${completedLevels.clamp(0, 27)} / 27',
      ),
      _BadgeInfo(
        icon: Icons.emoji_events_rounded,
        color: const Color(0xffffb8d8),
        unlocked: trophyUnlocked,
        title: context.tr('Ada Fatihi', 'Island Master'),
        subtitle: context.tr('Tüm 48 bölümü bitir', 'Complete all 48 levels'),
        progress: (completedLevels / 48).clamp(0.0, 1.0),
        progressLabel: '$completedLevels / 48',
      ),
    ];

    final filteredEntries = bestEntries.where((entry) {
      return switch (_filter) {
        _TimeFilter.all => true,
        _TimeFilter.threeStars => save.stars(entry.key) >= 3,
        _TimeFilter.underMinute => entry.value <= 60,
      };
    }).toList();

    if (_sort == _TimeSort.fastest) {
      filteredEntries.sort((a, b) => a.value.compareTo(b.value));
    } else {
      filteredEntries.sort((a, b) => a.key.compareTo(b.key));
    }

    final selectedBadge =
        _selectedBadge != null && _selectedBadge! < badges.length
        ? badges[_selectedBadge!]
        : null;

    return ListView(
      controller: widget.controller,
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
                context.tr('Kayıtlar ve Rozetler', 'Records & Badges'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xff1a2639),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                '${records.badgeCount} / ${records.badgeTotal}',
                style: const TextStyle(
                  color: Color(0xffffcf75),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, color: Colors.white70),
              tooltip: context.tr('Kapat', 'Close'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.explore_rounded,
                color: const Color(0xff6ce8d2),
                label: context.tr('Seviye', 'Progress'),
                value: '$completedLevels / 48',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: Icons.star_rounded,
                color: const Color(0xffffcf75),
                label: context.tr('Yıldız', 'Stars'),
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
                icon: Icons.gesture_rounded,
                color: const Color(0xffffb8d8),
                label: context.tr('Yumak', 'Yarn'),
                value: '${journal.yarn}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: Icons.local_fire_department_rounded,
                color: const Color(0xffffae70),
                label: context.tr('Seri', 'Streak'),
                value:
                    '$currentStreak (${context.tr('En iyi', 'Best')}: $bestStreak)',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _TrophyCard(
          unlocked: trophyUnlocked,
          completedLevels: completedLevels,
          onTap: trophyUnlocked
              ? () => AwardPage.open(context, save, trophy: true)
              : null,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('Rozetler', 'Badges'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              context.tr('Detay için dokun', 'Tap for details'),
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < badges.length; i++)
              _BadgeTile(
                badge: badges[i],
                selected: _selectedBadge == i,
                onTap: () => setState(() {
                  _selectedBadge = _selectedBadge == i ? null : i;
                }),
              ),
          ],
        ),
        if (selectedBadge != null) ...[
          const SizedBox(height: 12),
          _BadgeDetailCard(badge: selectedBadge),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('En İyi Süreler', 'Best Times'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            _FilterChipButton(
              label: _sort == _TimeSort.level
                  ? context.tr('Bölüm', 'Level')
                  : context.tr('En Hızlı', 'Fastest'),
              icon: Icons.swap_vert_rounded,
              selected: true,
              onTap: () => setState(() {
                _sort = _sort == _TimeSort.level
                    ? _TimeSort.fastest
                    : _TimeSort.level;
              }),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _FilterChipButton(
              label: context.tr('Tümü', 'All'),
              selected: _filter == _TimeFilter.all,
              onTap: () => setState(() => _filter = _TimeFilter.all),
            ),
            _FilterChipButton(
              label: '3★',
              selected: _filter == _TimeFilter.threeStars,
              onTap: () => setState(() => _filter = _TimeFilter.threeStars),
            ),
            _FilterChipButton(
              label: '< 60s',
              selected: _filter == _TimeFilter.underMinute,
              onTap: () => setState(() => _filter = _TimeFilter.underMinute),
            ),
          ],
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
              context.tr(
                'Henüz tamamlanan bölüm yok.',
                'No completed levels yet.',
              ),
              style: const TextStyle(color: Colors.white60, fontSize: 14),
            ),
          )
        else if (filteredEntries.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xff14223d),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Text(
              context.tr(
                'Bu filtreye uyan süre yok.',
                'No times match this filter.',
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
                for (var i = 0; i < filteredEntries.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: Colors.white10),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Text(
                          context.tr(
                            'Bölüm ${filteredEntries[i].key}',
                            'Level ${filteredEntries[i].key}',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        StarRating(
                          stars: save.stars(filteredEntries[i].key),
                          size: 16,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _formatDuration(filteredEntries[i].value),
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
    );
  }
}

class _TrophyCard extends StatelessWidget {
  const _TrophyCard({
    required this.unlocked,
    required this.completedLevels,
    this.onTap,
  });

  final bool unlocked;
  final int completedLevels;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = unlocked ? const Color(0xffffcf75) : const Color(0xff79caff);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: unlocked
                ? color.withValues(alpha: 0.14)
                : const Color(0xff14223d),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: unlocked ? color.withValues(alpha: 0.5) : Colors.white12,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.emoji_events_rounded,
                color: unlocked ? color : Colors.white38,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      unlocked
                          ? context.tr(
                              'Altın Pati Kupası Açıldı!',
                              'Golden Paw Trophy Unlocked!',
                            )
                          : context.tr(
                              'Altın Pati Kupası',
                              'Golden Paw Trophy',
                            ),
                      style: TextStyle(
                        color: unlocked ? Colors.white : Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (unlocked)
                      Text(
                        context.tr(
                          'Kupayı görüntülemek için dokun',
                          'Tap to view your trophy',
                        ),
                        style: TextStyle(color: color, fontSize: 12),
                      )
                    else
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (completedLevels / 48).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: Colors.white12,
                          valueColor: AlwaysStoppedAnimation(color),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                unlocked ? '48 / 48' : '$completedLevels / 48',
                style: TextStyle(
                  color: unlocked ? color : Colors.white54,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
                  overflow: TextOverflow.ellipsis,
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
    required this.progress,
    required this.progressLabel,
  });

  final IconData icon;
  final Color color;
  final bool unlocked;
  final String title;
  final String subtitle;
  final double progress;
  final String progressLabel;
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  final _BadgeInfo badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = badge.unlocked
        ? badge.color.withValues(alpha: 0.14)
        : const Color(0xff14223d);
    final border = selected
        ? Colors.white70
        : badge.unlocked
        ? badge.color.withValues(alpha: 0.5)
        : Colors.white12;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 156,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border, width: selected ? 1.5 : 1),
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
        ),
      ),
    );
  }
}

class _BadgeDetailCard extends StatelessWidget {
  const _BadgeDetailCard({required this.badge});

  final _BadgeInfo badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xff172744),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: badge.color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(badge.icon, color: badge.color, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  badge.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                badge.unlocked
                    ? context.tr('Açıldı', 'Unlocked')
                    : context.tr('Kilitli', 'Locked'),
                style: TextStyle(
                  color: badge.unlocked ? badge.color : Colors.white54,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            badge.subtitle,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: badge.progress,
                    minHeight: 6,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation(badge.color),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                badge.progressLabel,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xff6ce8d2).withValues(alpha: 0.16)
                : const Color(0xff14223d),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? const Color(0xff6ce8d2) : Colors.white12,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? const Color(0xff6ce8d2) : Colors.white70,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? const Color(0xff6ce8d2) : Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatDuration(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
