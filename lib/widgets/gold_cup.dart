import 'package:flutter/material.dart';

import '../free/free_mesh.dart';
import '../free/hex_cup.dart';
import '../l10n/language.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import '../viewer/glb_3d_viewer.dart';
import 'score_card.dart';

class GoldCup extends StatelessWidget {
  const GoldCup({
    super.key,
    required this.player,
    required this.hex,
    required this.score,
  });

  final String player;
  final bool hex;
  final int score;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(
        colors: [Color(0xff193c53), Color(0xff071424)],
        radius: .69,
      ),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        FutureBuilder<FreeMesh>(
          future: FreeMesh.load(hexCup),
          builder: (context, snap) => snap.hasData
              ? Glb3DViewer.fromMesh(
                  mesh: snap.requireData.full,
                  initialZoom: 1.30,
                  autoRotate: !GameSettingsScope.of(context).reducedMotion,
                )
              : const Center(
                  child: Icon(
                    Icons.emoji_events,
                    color: Colors.amber,
                    size: 86,
                  ),
                ),
        ),
        Positioned(
          top: 6,
          right: 6,
          child: IconButton.filledTonal(
            key: const ValueKey('share_cup'),
            tooltip: context.tr('Kupayı paylaş', 'Share trophy'),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xff25354b),
              foregroundColor: const Color(0xffffd379),
            ),
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              GameFeedback.button(context);
              Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) =>
                      ScorePreview.cup(player: player, hex: hex, score: score),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
