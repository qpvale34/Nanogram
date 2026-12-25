import '../services/studio_shop.dart';
import 'studio_collectible.dart';

import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../services/game_feedback.dart';

class GameAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GameAppBar({
    super.key,
    required this.title,
    required this.player,
    required this.solved,
    required this.total,
    required this.onHome,
    this.trophyAction,
    this.onSupport,
    required this.onShop,
  });

  final String title;
  final String player;
  final int solved;
  final int total;
  final VoidCallback onHome;
  final VoidCallback onShop;
  final VoidCallback? onSupport;
  final Widget? trophyAction;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    automaticallyImplyLeading: false,
    titleSpacing: 8,
    title: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (StudioScope.maybeOf(context)?.badge case final Studio badge
              when !badge.free)
            SizedBox.square(
              dimension: 34,
              child: StudioCollectible(item: badge),
            ),
          Text('$title · $player'),
        ],
      ),
    ),
    actions: [
      ?trophyAction,
      Text(
        '$solved/$total ${context.tr('kupa', 'trophies')}',
        style: const TextStyle(fontSize: 13),
      ),
      if (onSupport != null)
        IconButton(
          key: const ValueKey('game_support'),
          tooltip: context.tr('Destek ol', 'Support'),
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          padding: EdgeInsets.zero,
          iconSize: 20,
          icon: const Icon(Icons.favorite_rounded, color: Color(0xffef4444)),
          onPressed: () {
            GameFeedback.button(context);
            onSupport!();
          },
        ),
      IconButton(
        key: const ValueKey('game_shop'),
        tooltip: context.tr('Mağaza', 'Shop'),
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        padding: EdgeInsets.zero,
        iconSize: 20,
        icon: const Icon(Icons.diamond_rounded, color: Color(0xff83e6fd)),
        onPressed: onShop,
      ),
      IconButton(
        key: const ValueKey('home_menu_button'),
        tooltip: context.tr('Ana menü', 'Main menu'),
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        padding: EdgeInsets.zero,
        iconSize: 20,
        icon: const Icon(Icons.home_rounded),
        onPressed: () {
          GameFeedback.button(context);
          onHome();
        },
      ),
      const SizedBox(width: 4),
    ],
  );
}
