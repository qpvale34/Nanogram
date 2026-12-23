import 'package:flutter/material.dart';

import '../l10n/language.dart';
import 'campaign.dart';
import 'cat.dart';
import 'motion.dart';
import 'options.dart';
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
  });
  final Campaign save;
  final VoidCallback enter, create, players, collection, premium;

  @override
  Widget build(BuildContext context) {
    final access = PremiumAccess(save);
    final island = Island.of(save.unlocked);
    final journal = CatJournal(save);
    final records = NanoRecords(save);
    final accent = access.accent;
    final named = save.displayName.isNotEmpty;
    final cat = journal.favorite ?? island.index;
    return Scaffold(
      backgroundColor: access.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -.48),
            radius: .96,
            colors: [
              Color.lerp(access.background, accent, .26)!,
              access.background,
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (_, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: box.maxHeight,
                  minWidth: box.maxWidth,
                ),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 464),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            if (named)
                              Expanded(
                                child: TextButton.icon(
                                  key: const ValueKey('nano_players'),
                                  onPressed: players,
                                  style: TextButton.styleFrom(
                                    foregroundColor: accent,
                                    alignment: Alignment.centerLeft,
                                  ),
                                  icon: const Icon(
                                    Icons.person_rounded,
                                    size: 20,
                                  ),
                                  label: Text(
                                    save.displayName,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                              )
                            else
                              const Spacer(),
                            TextButton.icon(
                              key: const ValueKey('nano_settings'),
                              onPressed: () => showNanoOptions(context),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(
                                Icons.settings_rounded,
                                size: 20,
                              ),
                              label: Text(context.tr('Ayarlar', 'Settings')),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.pets_rounded, color: accent, size: 34),
                              const SizedBox(width: 10),
                              const Text(
                                'NANODOKU',
                                style: TextStyle(
                                  fontSize: 32,
                                  letterSpacing: 2.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Reaction(
                          Beat.arrival,
                          child: IslandPortrait(
                            island: islands[cat],
                            height: (box.maxHeight * .30).clamp(155.0, 270.0),
                            charm: journal.charm,
                            wings: journal.wings,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          key: const ValueKey('nano_enter'),
                          onPressed: enter,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 60),
                            backgroundColor: accent,
                            foregroundColor: const Color(0xff071524),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 32),
                          label: Text(
                            named
                                ? context.tr(
                                    'Oyna  ·  Bölüm ${save.unlocked}',
                                    'Play  ·  Level ${save.unlocked}',
                                  )
                                : context.tr('Oyna', 'Play'),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (named)
                          TextButton.icon(
                            key: const ValueKey('nano_new_game'),
                            onPressed: create,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white70,
                            ),
                            icon: const Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 18,
                            ),
                            label: Text(context.tr('Yeni oyun', 'New game')),
                          )
                        else
                          const SizedBox(height: 22),
                        Row(
                          children: [
                            _tile(
                              'nano_collection',
                              collection,
                              const Color(0xff86f2dc),
                              Tabby(
                                size: 48,
                                index: cat,
                                wings: journal.wings,
                                charm: journal.charm,
                              ),
                              context.tr('Kedi Evi', 'Cat House'),
                              context.tr(
                                '${journal.completed(DateTime.now())}/3 görev · ${journal.yarn} yumak',
                                '${journal.completed(DateTime.now())}/3 tasks · ${journal.yarn} yarn',
                              ),
                            ),
                            const SizedBox(width: 12),
                            _tile(
                              'nano_records',
                              () => showNanoRecords(context, save),
                              const Color(0xffcfc2ff),
                              const Icon(
                                Icons.workspace_premium_rounded,
                                color: Color(0xffd9c5ff),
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
                          ],
                        ),
                        const SizedBox(height: 12),
                        Material(
                          color: const Color(0xff392e2c),
                          borderRadius: BorderRadius.circular(19),
                          child: InkWell(
                            key: const ValueKey('nano_premium'),
                            onTap: premium,
                            borderRadius: BorderRadius.circular(19),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.diamond_rounded,
                                    color: Color(0xffffda87),
                                    size: 26,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          access.active
                                              ? context.tr(
                                                  'Premium aktif',
                                                  'Premium active',
                                                )
                                              : 'Premium',
                                          style: const TextStyle(
                                            color: Color(0xffffda87),
                                            fontWeight: FontWeight.w900,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          context.tr(
                                            'Temalar, kanatlar ve efektler',
                                            'Themes, wings and effects',
                                          ),
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xffffda87),
                                  ),
                                ],
                              ),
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

  Widget _tile(
    String id,
    VoidCallback open,
    Color tint,
    Widget art,
    String title,
    String detail,
  ) => Expanded(
    child: Material(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: tint.withValues(alpha: .23)),
      ),
      color: Color.lerp(const Color(0xff071524), tint, .12),
      child: InkWell(
        key: ValueKey(id),
        borderRadius: BorderRadius.circular(20),
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 14),
          child: Column(
            children: [
              SizedBox(height: 48, child: Center(child: art)),
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: tint,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  detail,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
