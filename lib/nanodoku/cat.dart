import 'package:flutter/material.dart';

import 'campaign.dart';

const charms = [
  (Icons.block_rounded, Color(0xff98aec4)),
  (Icons.favorite_rounded, Color(0xffff749b)),
  (Icons.ac_unit_rounded, Color(0xff64eaff)),
  (Icons.local_florist_rounded, Color(0xffffab74)),
  (Icons.nightlight_round, Color(0xffbe95ff)),
  (Icons.diamond_rounded, Color(0xffffd368)),
];

class Pendant extends StatelessWidget {
  const Pendant(this.index, this.size, {super.key});
  final int index;
  final double size;
  @override
  Widget build(BuildContext context) {
    final (icon, tint) = charms[index];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-.3, -.55),
          radius: .95,
          colors: [
            Color.lerp(tint, Colors.white, .6)!,
            tint,
            Color.lerp(tint, Colors.black, .28)!,
          ],
        ),
        border: Border.all(color: const Color(0xffffedb4), width: size * .065),
        boxShadow: [
          BoxShadow(
            color: Colors.black38,
            blurRadius: size * .15,
            offset: Offset(0, size * .07),
          ),
        ],
      ),
      child: Icon(icon, color: const Color(0xff182437), size: size * .65),
    );
  }
}

/// One cached 3×2 atlas for the island, collection and every board cell.
class Tabby extends StatelessWidget {
  const Tabby({
    super.key,
    this.size = 32,
    this.happy = false,
    this.index = 0,
    this.charm = 0,
  });
  final double size;
  final bool happy;
  final int index, charm;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          child: OverflowBox(
            minWidth: size * 3,
            maxWidth: size * 3,
            minHeight: size * 2,
            maxHeight: size * 2,
            alignment: Alignment(index % 3 - 1.0, index < 3 ? -1 : 1),
            child: Image.asset(
              'assets/nanodoku/kittens.png',
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          ),
        ),
        if (charm > 0)
          Align(
            alignment: Alignment.bottomCenter,
            child: Pendant(charm, size * .245),
          ),
        if (happy)
          Align(
            alignment: Alignment.topRight,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: const Color(0xffffef97),
              size: size * .33,
              shadows: const [Shadow(blurRadius: 4, color: Colors.orange)],
            ),
          ),
      ],
    ),
  );
}

class IslandPortrait extends StatelessWidget {
  const IslandPortrait({
    super.key,
    required this.island,
    required this.height,
    required this.charm,
  });
  final Island island;
  final double height;
  final int charm;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Center(
      child: AspectRatio(
        aspectRatio: 1.5,
        child: LayoutBuilder(
          builder: (_, box) => Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(island.portrait, semanticLabel: island.cat),
              Align(
                alignment: const Alignment(0, .51),
                child: FractionallySizedBox(
                  widthFactor: .48,
                  heightFactor: .09,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.rectangle,
                      borderRadius: BorderRadius.circular(100),
                      boxShadow: const [
                        BoxShadow(blurRadius: 6, color: Colors.black38),
                      ],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(0, -.60),
                child: Tabby(
                  index: island.index,
                  size: box.maxHeight * .78,
                  charm: charm,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
