import 'package:flutter/material.dart';

/// Bob renders both expressions offline. Every tile shares the image cache.
class Tabby extends StatelessWidget {
  const Tabby({super.key, this.size = 32, this.happy = false});

  final double size;
  final bool happy;

  @override
  Widget build(BuildContext context) => Image.asset(
    happy ? 'assets/nanodoku/tabby_happy.png' : 'assets/nanodoku/tabby.png',
    width: size,
    height: size,
    gaplessPlayback: true,
    excludeFromSemantics: true,
  );
}
