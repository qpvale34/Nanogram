import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/board.dart';

void main() {
  testWidgets('daily and normal marks stay separate and persist', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const Nanogram3DApp.nanodoku());
    await tester.pumpAndSettle();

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
}
