import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_model.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final model in blueprints) {
    test('All blocks in ${model.title} can be tapped from the six views', () {
      final reached = <Cell>{};
      for (final side in ViewSide.values) {
        final projection = FreeProjection(
          model,
          const Size(360, 310),
          side.yaw,
          side.pitch,
        );
        for (final cell in model.cells.keys) {
          final point = projection.centerOf(cell);
          if (projection.pick(point) == cell) reached.add(cell);
        }
      }
      expect(model.cells.keys.toSet().difference(reached), isEmpty);
    });
  }
}
