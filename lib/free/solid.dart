import 'dart:math' as math;
import 'dart:ui';

import 'free_model.dart';

// Local space is a unit cube. Each polygon is wound outwards.
class V {
  const V(this.x, this.y, this.z);
  final double x, y, z;
  V operator +(V b) => V(x + b.x, y + b.y, z + b.z);
  V operator -(V b) => V(x - b.x, y - b.y, z - b.z);
  V operator *(double t) => V(x * t, y * t, z * t);
  double dot(V b) => x * b.x + y * b.y + z * b.z;
  V cross(V b) => V(y * b.z - z * b.y, z * b.x - x * b.z, x * b.y - y * b.x);
  V get unit => this * (1 / math.sqrt(dot(this)));
  V turn(int q) => switch (q % 4) {
    1 => V(z, y, -x),
    2 => V(-x, y, -z),
    3 => V(-z, y, x),
    _ => this,
  };
}

class Facet {
  Facet(this.points);
  final List<V> points;
  late final V normal = (points[1] - points[0])
      .cross(points[2] - points[0])
      .unit;
  late final V center = points.reduce((a, b) => a + b) * (1 / points.length);
}

final _cache = <(BlockShape, int), List<Facet>>{};
List<Facet> solid(BlockShape shape, int yaw) => _cache.putIfAbsent(
  (shape, yaw),
  () {
    final result = <Facet>[];
    void add(List<V> polygon) =>
        result.add(Facet([for (final p in polygon) p.turn(yaw)]));
    void sides(List<V> front, List<V> back) {
      for (int i = 0; i < front.length; i++) {
        final j = (i + 1) % front.length;
        add([front[i], back[i], back[j], front[j]]);
      }
    }

    // Profiles run counterclockwise in XY, or X/-Z for vertical extrusions.
    void extrude(List<Offset> profile, double half, {bool upright = false}) {
      List<V> cap(double d) => [
        for (final p in profile) upright ? V(p.dx, d, -p.dy) : V(p.dx, p.dy, d),
      ];
      final front = cap(half), back = cap(-half);
      add(front);
      add(back.reversed.toList());
      sides(front, back);
    }

    List<Offset> radial(int n, double radius, {bool star = false}) =>
        List.generate(
          n,
          (i) => Offset.fromDirection(
            math.pi / 2 + 2 * math.pi * i / n,
            star && i.isOdd ? radius * .5 : radius,
          ),
        );
    const h = .488;
    switch (shape) {
      case BlockShape.cube:
      case BlockShape.brick:
        final top = shape == BlockShape.brick ? 0.135 : h;
        extrude([
          const Offset(-h, -h),
          const Offset(h, -h),
          Offset(h, top),
          Offset(-h, top),
        ], h);
      case BlockShape.wedge:
        extrude(const [Offset(-h, -h), Offset(h, -h), Offset(h, h)], h);
      case BlockShape.cylinder:
        extrude(radial(16, h), h, upright: true);
      case BlockShape.star:
        extrude(radial(10, .5, star: true), .25);
      case BlockShape.pyramid:
        const base = [V(-h, -h, h), V(h, -h, h), V(h, -h, -h), V(-h, -h, -h)];
        add(base.reversed.toList());
        for (int i = 0; i < 4; i++) {
          add([base[i], base[(i + 1) % 4], const V(0, h, 0)]);
        }
      case BlockShape.ring:
        List<V> loop(double r, double z) => [
          for (final p in radial(16, r)) V(p.dx, p.dy, z),
        ];
        final a = loop(h, .35),
            b = loop(h, -.35),
            c = loop(.27, .35),
            d = loop(.27, -.35);
        sides(a, b);
        sides(d, c);
        for (int i = 0; i < a.length; i++) {
          final j = (i + 1) % a.length;
          add([a[i], a[j], c[j], c[i]]);
          add([b[j], b[i], d[i], d[j]]);
        }
    }
    return result;
  },
);
