import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/edition.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reklam_getirisi_uygulamasi/screens/settings_screen.dart';
import 'package:reklam_getirisi_uygulamasi/settings/game_settings.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/slot_style.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/neon_menu_button.dart';

void main() {
  test('GameSettings hexSlots defaults, copyWith, equality, and hashCode', () {
    const defaults = GameSettings();
    expect(defaults.hexSlots, isFalse);
    expect(defaults.hexBoardWire, isFalse);

    final updated = defaults.copyWith(hexSlots: true, hexBoardWire: true);
    expect(updated.hexSlots, isTrue);
    expect(updated.hexBoardWire, isTrue);
    expect(updated, isNot(equals(defaults)));

    expect(
      updated.copyWith(hexSlots: false, hexBoardWire: false),
      equals(defaults),
    );
    expect(
      updated.copyWith(hexSlots: false, hexBoardWire: false).hashCode,
      equals(defaults.hashCode),
    );
  });

  test('GameSettingsController persists and resets hexSlots', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final controller = GameSettingsController();
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.value.hexSlots, isFalse);
    expect(controller.value.hexBoardWire, isFalse);

    controller.setHexSlots(true);
    controller.setHexBoardWire(true);
    expect(controller.value.hexSlots, isTrue);
    expect(controller.value.hexBoardWire, isTrue);

    await Future<void>.delayed(Duration.zero);

    final reloaded = GameSettingsController();
    addTearDown(reloaded.dispose);
    await reloaded.load();
    expect(reloaded.value.hexSlots, isTrue);
    expect(reloaded.value.hexBoardWire, isTrue);

    reloaded.resetDefaults();
    expect(reloaded.value.hexSlots, isFalse);
    expect(reloaded.value.hexBoardWire, isFalse);
  });

  testWidgets('SettingsScreen slot_style subpage works at 360x640', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final controller = GameSettingsController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      GameSettingsScope(
        controller: controller,
        child: MaterialApp(
          home: SettingsScreen(premium: false, onPremium: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final slotStyleButton = find.byKey(const ValueKey('slot_style'));
    await tester.ensureVisible(slotStyleButton);
    expect(find.text('Boş blok görünümü'), findsOneWidget);
    await tester.tap(slotStyleButton);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('slots_nano')),
      isHexApp ? findsNothing : findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('slots_hex')),
      isHexApp ? findsNothing : findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('hex_board_shaded')),
      isHexApp ? findsOneWidget : findsNothing,
    );
    expect(
      find.byKey(const ValueKey('hex_board_wire')),
      isHexApp ? findsOneWidget : findsNothing,
    );
    expect(find.byType(SlotStyleSample), findsNWidgets(2));
    expect(find.text('Çizgili yüzeyler'), findsOneWidget);
    expect(find.text('Gölgeli yüzeyler'), findsOneWidget);

    if (!isHexApp) {
      final nanoButton = tester.widget<NeonMenuButton>(
        find.byKey(const ValueKey('slots_nano')),
      );
      final hexButton = tester.widget<NeonMenuButton>(
        find.byKey(const ValueKey('slots_hex')),
      );
      expect(nanoButton.highlighted, isTrue);
      expect(hexButton.highlighted, isFalse);

      await tester.tap(find.byKey(const ValueKey('slots_hex')));
      await tester.pumpAndSettle();

      expect(controller.value.hexSlots, isTrue);
      expect(
        tester
            .widget<NeonMenuButton>(find.byKey(const ValueKey('slots_hex')))
            .highlighted,
        isTrue,
      );
      expect(
        tester
            .widget<NeonMenuButton>(find.byKey(const ValueKey('slots_nano')))
            .highlighted,
        isFalse,
      );
    }

    controller.setEnglish(true);
    await tester.pumpAndSettle();
    expect(find.text('Empty block style'), findsOneWidget);
    expect(find.text('Lined surfaces'), findsOneWidget);
    expect(find.text('Shaded surfaces'), findsOneWidget);

    if (isHexApp) {
      await tester.tap(find.byKey(const ValueKey('hex_board_wire')));
      await tester.pumpAndSettle();
      expect(controller.value.hexBoardWire, isTrue);
      expect(
        tester
            .widget<NeonMenuButton>(
              find.byKey(const ValueKey('hex_board_wire')),
            )
            .highlighted,
        isTrue,
      );
      expect(
        tester
            .widget<NeonMenuButton>(
              find.byKey(const ValueKey('hex_board_shaded')),
            )
            .highlighted,
        isFalse,
      );

      await tester.tap(find.byKey(const ValueKey('hex_board_shaded')));
      await tester.pumpAndSettle();
      expect(controller.value.hexBoardWire, isFalse);
    }
    expect(tester.takeException(), isNull);
  });
}
