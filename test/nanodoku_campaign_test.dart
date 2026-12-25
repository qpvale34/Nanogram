import 'package:reklam_getirisi_uygulamasi/nanodoku/cat.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/board.dart';

import 'support/nano_enter.dart';

void main() {
  testWidgets('daily and normal marks stay separate and persist', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const Nanogram3DApp.nanodoku());
    await tester.pumpAndSettle();
    await enterNanodokuMap(tester);

    final playFinder = find.byKey(const ValueKey('nano_play'));
    await tester.ensureVisible(playFinder);
    await tester.tap(playFinder);
    await tester.pumpAndSettle();

    final cell0 = find.byKey(const ValueKey('nano_cell_0'));
    await tester.ensureVisible(cell0);
    await tester.tap(cell0);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nano_mark_0')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    final dailyFinder = find.byKey(const ValueKey('nano_daily'));
    await tester.ensureVisible(dailyFinder);
    await tester.tap(dailyFinder);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('nano_mark_0')), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.ensureVisible(playFinder);
    await tester.tap(playFinder);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nano_mark_0')), findsOneWidget);
  });

  testWidgets('solving level 1 unlocks and opens level 2', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const Nanogram3DApp.nanodoku());
    await tester.pumpAndSettle();
    await enterNanodokuMap(tester);

    final playFinder = find.byKey(const ValueKey('nano_play'));
    await tester.ensureVisible(playFinder);
    await tester.tap(playFinder);
    await tester.pumpAndSettle();

    final board = NanodokuBoard.forLevel(1);
    for (int row = 0; row < board.size; row++) {
      final index = row * board.size + board.columns[row];
      final cell = find.byKey(ValueKey('nano_cell_$index'));
      await tester.ensureVisible(cell);
      await tester.longPress(cell);
      await tester.pumpAndSettle();
    }

    expect(find.byKey(const ValueKey('nano_next')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.ensureVisible(playFinder);
    await tester.tap(playFinder);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('nano_board_2')), findsOneWidget);
  });
  testWidgets('Island milestones unlock the next map and endless play', (
    tester,
  ) async {
    for (final level in [6, 12, 18, 27, 36, 48]) {
      final board = NanodokuBoard.forLevel(level);
      SharedPreferences.setMockInitialValues({
        'nanodoku_v1:': <String>[
          '$level',
          for (var r = 1; r < board.size; r++)
            'c${r * board.size + board.columns[r]}',
        ],
      });
      await tester.pumpWidget(Nanogram3DApp.nanodoku(key: ValueKey(level)));
      await tester.pumpAndSettle();
      await enterNanodokuMap(tester);
      Future<void> tap(String key) async {
        final target = find.byKey(ValueKey(key));
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('nano_play');
      final last = find.byKey(ValueKey('nano_cell_${board.columns[0]}'));
      await tester.ensureVisible(last);
      await tester.longPress(last);
      await tester.pumpAndSettle();
      if (level == 48) {
        expect(find.byKey(const ValueKey('nano_send_card')), findsOneWidget);
        await tap('nano_next');
        expect(find.byKey(const ValueKey('nano_share_level')), findsOneWidget);
      }
      await tap('nano_next');
      if (level == 48) {
        await tap('nano_trophy');
        await tap('nano_next');
      }
      if (level < 48) {
        expect(find.byKey(ValueKey('nano_level_${level + 1}')), findsOneWidget);
      }
      if (level == 6) {
        await tap('nano_collection');
        await tap('nano_pick_0');
        await tap('nano_charm_1');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      await tap('nano_play');
      if (level == 6) {
        final avatar = tester.widget<Tabby>(find.byType(Tabby).first);
        expect(avatar.index, 0);
        expect(avatar.charm, 1);
      }
      expect(find.byKey(ValueKey('nano_board_${level + 1}')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  });
}
