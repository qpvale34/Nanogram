import 'package:reklam_getirisi_uygulamasi/free/free_mesh.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/edition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/screens/shop_screen.dart';
import 'package:reklam_getirisi_uygulamasi/services/studio_shop.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (isHexApp) await FreeMesh.load(blueprints.first);
  });
  testWidgets(
    'Home rotates, settings shop restores and applies verified purchases',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final messenger = tester.binding.defaultBinaryMessenger;
      var bought = false;
      messenger.setMockMethodCallHandler(StudioShop.channel, (call) async {
        switch (call.method) {
          case 'restore':
            return {
              'owned': [if (bought) 'studio_aurora'],
              'pending': <String>[],
            };
          case 'prices':
            return {'studio_aurora': '₺25,99'};
          case 'buy':
            expect(call.arguments['price'], '₺25,99');
            expect(call.arguments['ids'], ['studio_aurora']);
            bought = true;
            return 'ok';
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(StudioShop.channel, null),
      );
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump();
      expect(
        tester.widget<Glb3DViewer>(find.byType(Glb3DViewer)).autoRotate,
        isTrue,
      );
      Future<void> tap(String key) async {
        final target = find.byKey(ValueKey(key));
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('menu_settings_button');
      await tap('menu_shop');
      expect(find.textContaining('₺25,99'), findsOneWidget);
      final shop = StudioScope.read(tester.element(find.byType(ShopScreen)));
      await tester.ensureVisible(find.byKey(const ValueKey('shop_aurora')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('shop_aurora')));
      await tester.pump();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm_buy')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(shop.selected, Studio.classic);
      await shop.refresh();
      await tester.pumpAndSettle();
      await tap('shop_apply_purchase');
      expect(shop.selected, Studio.aurora);
      final selected = find.byKey(const ValueKey('shop_aurora'));
      // The label and chip change the card height. Scroll back to the
      // product after the purchase sheet has been dismissed.
      expect(find.byType(ShopScreen), findsOneWidget);
      final catalog = find
          .descendant(
            of: find.byType(ShopScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      tester.state<ScrollableState>(catalog).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        selected,
        120,
        scrollable: catalog,
        maxScrolls: 12,
      );
      await Scrollable.ensureVisible(tester.element(selected), alignment: 0.5);
      await tester.pumpAndSettle();
      expect(shop.isSelected(Studio.aurora), isTrue);
      expect(tester.widget<FilledButton>(selected).onPressed, isNull);
      expect(find.text('Seçili'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'Developer sale equips a badge and keeps Play inventory separate',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pump();
      Future<void> tap(String key) async {
        final target = find.byKey(ValueKey(key));
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('menu_settings_button');
      await tap('menu_shop');
      final shop = StudioScope.read(tester.element(find.byType(ShopScreen)));
      await tap('category_bundle');
      await tap('shop_signatureBadge');
      expect(shop.hasTests, isFalse);
      await tap('shop_test_buy');
      await tap('shop_apply_purchase');
      expect(shop.badge, Studio.signatureBadge);
      expect(shop.hasBundle, isFalse);
      await tap('shop_reset_tests');
      expect(shop.hasTests, isFalse);
      expect(shop.badge, Studio.badgeNone);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
