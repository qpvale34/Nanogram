import 'package:flutter/material.dart';

import '../l10n/language.dart';
import 'campaign.dart';
import 'cat.dart';
import 'motion.dart';
import 'parlor.dart';
import 'premium.dart';
import 'quests.dart';
import 'records.dart';

class NanoLobby extends StatelessWidget {
  const NanoLobby(
    this.save, {
    super.key,
    required this.enter,
    required this.create,
    required this.players,
    required this.collection,
    required this.premium,
    required this.settings,
  });
  final Campaign save;
  final VoidCallback enter, create, players, collection, premium, settings;

  @override
  Widget build(BuildContext context) {
    final access = PremiumAccess(save);
    final journal = CatJournal(save);
    final records = NanoRecords(save);
    final named = save.displayName.isNotEmpty;
    final cat = journal.favorite ?? Island.of(save.unlocked).index;
    final bg = access.themeIndex == 0
        ? const Color(0xffffd9bd)
        : Color.lerp(cream, access.accent, .44)!;
    return Scaffold(
      backgroundColor: cream,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cream, bg, cream],
            stops: const [0, .47, 1],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 490),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: PlayerCard(
                                save,
                                key: const ValueKey('nano_players'),
                                onTap: named ? players : enter,
                              ),
                            ),
                            const SizedBox(width: 10),
                            IconButton.filled(
                              key: const ValueKey('nano_settings'),
                              tooltip: context.tr('Ayarlar', 'Settings'),
                              onPressed: settings,
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: cocoa,
                                minimumSize: const Size.square(54),
                              ),
                              icon: const Icon(
                                Icons.settings_rounded,
                                size: 28,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _Wordmark(),
                        ),
                        const SizedBox(height: 10),
                        Reaction(
                          Beat.arrival,
                          child: IslandPortrait(
                            island: islands[cat],
                            height: (box.maxHeight * .30).clamp(148.0, 264.0),
                            charm: journal.charm,
                            wings: journal.wings,
                            mask: journal.mask,
                            earrings: journal.earrings,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: const ValueKey('nano_enter'),
                            onPressed: enter,
                            style: FilledButton.styleFrom(
                              backgroundColor: berry,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 15,
                              ),
                              elevation: 4,
                              shadowColor: berry,
                              textStyle: const TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            icon: const Icon(
                              Icons.play_arrow_rounded,
                              size: 30,
                            ),
                            label: Text(
                              named
                                  ? context.tr(
                                      'Devam et  ·  Bölüm ${save.unlocked}',
                                      'Continue  ·  Level ${save.unlocked}',
                                    )
                                  : context.tr('Oyna', 'Play'),
                            ),
                          ),
                        ),
                        if (named)
                          TextButton.icon(
                            key: const ValueKey('nano_new_game'),
                            onPressed: create,
                            icon: const Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 18,
                            ),
                            style: TextButton.styleFrom(foregroundColor: cocoa),
                            label: Text(
                              context.tr(
                                'Yeni oyuncuyla başla',
                                'Start with a new player',
                              ),
                            ),
                          )
                        else
                          const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _shortcut(
                                'nano_collection',
                                collection,
                                const Color(0xffd4f5ef),
                                Tabby(
                                  index: cat,
                                  size: 44,
                                  charm: journal.charm,
                                  wings: journal.wings,
                                  mask: journal.mask,
                                  earrings: journal.earrings,
                                ),
                                context.tr('Kedi Evi', 'Cat House'),
                                context.tr(
                                  '${journal.completed(DateTime.now())}/3 görev · ${journal.yarn} yumak',
                                  '${journal.completed(DateTime.now())}/3 tasks · ${journal.yarn} yarn',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _shortcut(
                                'nano_records',
                                () => showNanoRecords(context, save),
                                const Color(0xffebe2ff),
                                const Icon(
                                  Icons.workspace_premium_rounded,
                                  color: Color(0xff7750a6),
                                  size: 44,
                                ),
                                context.tr(
                                  'Kayıtlar ve rozetler',
                                  'Records & badges',
                                ),
                                context.tr(
                                  '${records.badgeCount}/${records.badgeTotal} rozet',
                                  '${records.badgeCount}/${records.badgeTotal} badges',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Material(
                          color: const Color(0xffffebba),
                          borderRadius: BorderRadius.circular(22),
                          child: ListTile(
                            key: const ValueKey('nano_premium'),
                            onTap: premium,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                            leading: const Icon(
                              Icons.diamond_rounded,
                              color: Color(0xffad681e),
                              size: 30,
                            ),
                            title: Text(
                              access.active
                                  ? context.tr(
                                      'Premium aktif',
                                      'Premium active',
                                    )
                                  : 'Premium',
                              style: const TextStyle(
                                color: cocoa,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            subtitle: Text(
                              context.tr(
                                'Balo maskeleri ve blok kaplamaları',
                                'Masquerade masks and block skins',
                              ),
                              style: const TextStyle(
                                color: cocoa,
                                fontSize: 12,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: cocoa,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _shortcut(
    String id,
    VoidCallback onTap,
    Color color,
    Widget icon,
    String title,
    String detail,
  ) {
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Colors.white, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey(id),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            children: [
              icon,
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  style: const TextStyle(
                    color: cocoa,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  detail,
                  style: const TextStyle(color: cocoa, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Nanodoku',
    excludeSemantics: true,
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('NAN', style: _logo),
        Icon(Icons.pets_rounded, size: 38, color: berry),
        Text('DOKU', style: _logo),
      ],
    ),
  );
  static const _logo = TextStyle(
    fontSize: 41,
    letterSpacing: 1,
    fontWeight: FontWeight.w900,
    color: cocoa,
    shadows: [Shadow(color: Colors.white, offset: Offset(0, 3))],
  );
}
