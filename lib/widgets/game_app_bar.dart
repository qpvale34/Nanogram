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
    required this.onShop,
  });

  final String title;
  final String player;
  final int solved;
  final int total;
  final VoidCallback onHome;
  final VoidCallback onShop;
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
      child: Text('$title · $player'),
    ),
    actions: [
      ?trophyAction,
      Text('$solved/$total ${context.tr('kupa', 'trophies')}'),
      IconButton(
        key: const ValueKey('game_shop'),
        tooltip: context.tr('Mağaza', 'Shop'),
        icon: const Icon(Icons.storefront_rounded, color: Color(0xff83e6fd)),
        onPressed: onShop,
      ),
      IconButton(
        key: const ValueKey('home_menu_button'),
        tooltip: context.tr('Ana menü', 'Main menu'),
        icon: const Icon(Icons.home_rounded),
        onPressed: () {
          GameFeedback.button(context);
          onHome();
        },
      ),
    ],
  );
}
