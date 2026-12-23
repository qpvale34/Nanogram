import 'package:flutter/material.dart';

import '../l10n/language.dart';
import 'campaign.dart';
import 'cat.dart';
import 'league.dart';
import 'quests.dart';

const cocoa = Color(0xff623e42);
const berry = Color(0xffbc394f);
const cream = Color(0xfffff7ef);

class PlayerCard extends StatelessWidget {
  const PlayerCard(
    this.save, {
    super.key,
    required this.onTap,
    this.edit = false,
  });
  final Campaign save;
  final VoidCallback onTap;
  final bool edit;
  @override
  Widget build(BuildContext context) {
    final journal = CatJournal(save);
    final named = save.displayName.isNotEmpty;
    final score = League(save).points;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(7, 6, 14, 6),
          child: Row(
            children: [
              CircleAvatar(
                radius: edit ? 30 : 22,
                backgroundColor: const Color(0xffffe4cb),
                child: Tabby(
                  index: journal.favorite ?? Island.of(save.unlocked).index,
                  mask: journal.mask,
                  earrings: journal.earrings,
                  size: edit ? 54 : 40,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      named
                          ? save.displayName
                          : context.tr('Oyuncu adı seç', 'Choose a name'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: cocoa,
                        fontSize: edit ? 19 : 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      context.tr(
                        '$score puan  ·  Bölüm ${save.unlocked}',
                        '$score pts  ·  Level ${save.unlocked}',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xff855c58),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                edit || !named ? Icons.edit_rounded : Icons.expand_more_rounded,
                color: berry,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
