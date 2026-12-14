import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../free/free_mesh.dart';
import '../free/free_model.dart';
import '../l10n/language.dart';
import '../models/nonogram_puzzle.dart';
import '../services/game_feedback.dart';
import '../viewer/glb_3d_viewer.dart';

String _id(Tool tool) => '${tool.$1.name}.${tool.$2.name}';

/// The introductory tray is already known. Track each later addition once,
/// independently of which order the player opens or replays the models in.
void announceBlocks(
  BuildContext context, {
  required String player,
  required bool hex,
  required Iterable<Tool> tools,
  required Iterable<Tool> initial,
  required bool restored,
  required bool Function() visible,
  required VoidCallback pause,
  required VoidCallback resume,
}) {
  final baseline = initial.map(_id).toSet();
  final candidates = tools.toSet()
    ..removeWhere((t) => baseline.contains(_id(t)));
  if (candidates.isEmpty) return;
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    if (!context.mounted || !visible()) return;
    final key = 'blocks_seen_v1:${hex ? 'hex' : 'nano'}:$player';
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!context.mounted ||
          !visible() ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      final seen = {...?prefs.getStringList(key)};
      final added = candidates.where((t) => seen.add(_id(t))).toList();
      if (added.isEmpty) return;
      if (restored) {
        await prefs.setStringList(key, seen.toList());
        return;
      }
      pause();
      try {
        await showDialog<void>(
          context: context,
          builder: (ctx) => _BlockDialog(added, hex),
        );
        await prefs.setStringList(key, seen.toList());
      } finally {
        if (context.mounted) resume();
      }
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  });
}

class _BlockDialog extends StatelessWidget {
  const _BlockDialog(this.tools, this.hex);
  final List<Tool> tools;
  final bool hex;

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: const ValueKey('new_blocks_popup'),
    backgroundColor: const Color(0xff0a2033),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: Color(0xff53dff6)),
    ),
    scrollable: true,
    title: Text(
      context.tr('Tebrikler!', 'Congratulations!'),
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Color(0xffffd374),
        fontWeight: FontWeight.w900,
      ),
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.tr('Yeni bloklar eklendi', 'New blocks unlocked'),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 12,
          children: [
            for (final (ore, shape) in tools)
              SizedBox(
                width: 94,
                child: Column(
                  children: [
                    SizedBox.square(
                      dimension: 60,
                      child: hex
                          ? GlbMeshIcon(
                              mesh: FreeMesh.icon((ore, shape)),
                              zoom: 1.45,
                            )
                          : TrophyOreIcon(ore: ore),
                    ),
                    Text(
                      context.localized(ore.label),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (hex)
                      Text(
                        context.localized(shape.label),
                        style: const TextStyle(
                          color: Color(0xff9cddea),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ],
    ),
    actionsAlignment: MainAxisAlignment.center,
    actions: [
      FilledButton(
        key: const ValueKey('new_blocks_done'),
        onPressed: () {
          GameFeedback.button(context);
          Navigator.pop(context);
        },
        child: Text(context.tr('Devam et', 'Continue')),
      ),
    ],
  );
}
