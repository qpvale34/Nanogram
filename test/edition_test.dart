import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/edition.dart';
import 'package:reklam_getirisi_uygulamasi/services/studio_shop.dart';

void main() {
  test(
    'Edition products are independent and Premium includes the full collection',
    () {
      final products = Studio.values.where(
        (s) => !s.free && s != Studio.bundle,
      );
      expect(products.map((s) => s.id).toSet(), hasLength(28));
      final collectibles = products.where((s) => s.isSignature);
      expect(collectibles, hasLength(4));
      expect(
        collectibles.map((s) => s.id),
        everyElement(startsWith(isHexApp ? 'hex_' : 'nano_')),
      );
      expect(collectibles.map((s) => s.kind).toSet(), {
        StudioKind.badge,
        StudioKind.buddy,
        StudioKind.relic,
      });
    },
  );
}
