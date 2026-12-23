import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/nano_enter.dart';

void main() {
  testWidgets(
    'tutorial completes 7 steps, creates no campaign prefs, opens records modal',
    (tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const Nanogram3DApp.nanodoku());
      await tester.pumpAndSettle();

      final settingsButton = find.byKey(const ValueKey('nano_settings'));
      await tester.ensureVisible(settingsButton);
      await tester.tap(settingsButton);
      await tester.pumpAndSettle();

      final tutorialButton = find.byKey(const ValueKey('nano_tutorial'));
      await tester.ensureVisible(tutorialButton);
      await tester.tap(tutorialButton);
      await tester.pumpAndSettle();

      for (var step = 0; step < 7; step++) {
        final target = find.byKey(const ValueKey('lesson_target'));
        await tester.ensureVisible(target);
        if (step == 1 || step == 2) {
          await tester.tap(target);
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
        } else {
          await tester.longPress(target);
          await tester.pumpAndSettle();
        }
      }

      final doneButton = find.byKey(const ValueKey('lesson_done'));
      await tester.ensureVisible(doneButton);
      await tester.tap(doneButton);
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().where((k) => k.startsWith('nanodoku_v1:')),
        isEmpty,
      );

      final recordsButton = find.byKey(const ValueKey('nano_records'));
      await tester.ensureVisible(recordsButton);
      await tester.tap(recordsButton);
      await tester.pumpAndSettle();

      expect(find.byType(ModalBarrier), findsWidgets);
    },
  );

  testWidgets(
    'Undo a mark, then place a cat with free sparkles respecting system motion',
    (tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const Nanogram3DApp.nanodoku());
      await tester.pumpAndSettle();
      await enterNanodokuMap(tester);

      final playButton = find.byKey(const ValueKey('nano_play'));
      await tester.ensureVisible(playButton);
      await tester.tap(playButton);
      await tester.pumpAndSettle();

      final cell2 = find.byKey(const ValueKey('nano_cell_2'));
      await tester.ensureVisible(cell2);
      await tester.tap(cell2);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('nano_mark_2')), findsOneWidget);

      final undoButton = find.byKey(const ValueKey('nano_undo'));
      await tester.ensureVisible(undoButton);
      await tester.tap(undoButton);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('nano_mark_2')), findsNothing);
      await tester.longPress(find.byKey(const ValueKey('nano_cell_0')));
      await tester.pumpAndSettle();
      final rescued = find.byKey(const ValueKey('nano_cat_0'));
      expect(rescued, findsOneWidget);
      // Android CI disables system animations. Flutter's widget host enables them.
      final disabled = MediaQuery.of(tester.element(rescued)).disableAnimations;
      expect(
        find.byKey(const ValueKey('trail_0')),
        disabled ? findsNothing : findsOneWidget,
      );
    },
  );
}
