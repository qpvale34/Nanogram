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
  });

  final String title;
  final String player;
  final int solved;
  final int total;
  final VoidCallback onHome;
  final Widget? trophyAction;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    automaticallyImplyLeading: false,
    title: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text('$title · $player'),
    ),
    actions: [
      ?trophyAction,
      Text('$solved/$total ${context.tr('kupa', 'trophies')}'),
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
