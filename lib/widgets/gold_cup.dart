import 'package:flutter/material.dart';

import '../free/free_mesh.dart';
import '../free/hex_cup.dart';
import '../settings/game_settings.dart';
import '../viewer/glb_3d_viewer.dart';

class GoldCup extends StatelessWidget {
  const GoldCup({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(
        colors: [Color(0xff193c53), Color(0xff071424)],
        radius: .69,
      ),
    ),
    child: FutureBuilder<FreeMesh>(
      future: FreeMesh.load(hexCup),
      builder: (context, snap) => snap.hasData
          ? Glb3DViewer.fromMesh(
              mesh: snap.requireData.full,
              initialZoom: 1.30,
              autoRotate: !GameSettingsScope.of(context).reducedMotion,
            )
          : const Center(
              child: Icon(Icons.emoji_events, color: Colors.amber, size: 86),
            ),
    ),
  );
}
