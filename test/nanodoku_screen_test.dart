import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/board.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/screen.dart';
import 'package:reklam_getirisi_uygulamasi/settings/game_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: NanodokuScreen()));
    await tester.pumpAndSettle();
  }

  Future<void> tapCell(WidgetTester tester, int index) async {
    await tester.tap(find.byKey(ValueKey('nano_cell_$index')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Future<void> doubleTapCell(WidgetTester tester, int index) async {
    final finder = find.byKey(ValueKey('nano_cell_$index'));
    await tester.tap(finder);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(finder);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  testWidgets('tap toggles mark on empty cell', (tester) async {
    await pumpScreen(tester);

    expect(find.byKey(const ValueKey('nano_mark_0')), findsNothing);

    await tapCell(tester, 0);
    expect(find.byKey(const ValueKey('nano_mark_0')), findsOneWidget);

    await tapCell(tester, 0);
    expect(find.byKey(const ValueKey('nano_mark_0')), findsNothing);
  });

  testWidgets('double tap places solution and shows cat', (tester) async {
    await pumpScreen(tester);
    final board = NanodokuBoard.forLevel(1);
    final index = board.columns[0];

    await doubleTapCell(tester, index);
    expect(find.byKey(ValueKey('nano_cat_$index')), findsOneWidget);
  });

  testWidgets('3 different incorrect guesses show retry and tap resets', (
    tester,
  ) async {
    await pumpScreen(tester);
    final board = NanodokuBoard.forLevel(1);

    var wrongCount = 0;
    for (var row = 0; row < board.size && wrongCount < 3; row++) {
      for (var col = 0; col < board.size && wrongCount < 3; col++) {
        if (board.columns[row] != col) {
          await doubleTapCell(tester, row * board.size + col);
          wrongCount++;
        }
      }
    }

    expect(find.byKey(const ValueKey('nano_retry')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nano_retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('nano_retry')), findsNothing);
  });

  testWidgets('solving first level shows next and advances to 0/5', (
    tester,
  ) async {
    await pumpScreen(tester);
    final board = NanodokuBoard.forLevel(1);

    for (var row = 0; row < board.size; row++) {
      final index = row * board.size + board.columns[row];
      await doubleTapCell(tester, index);
    }

    expect(find.byKey(const ValueKey('nano_next')), findsOneWidget);
    expect(find.textContaining('+300'), findsOneWidget);

    final next = find.byKey(const ValueKey('nano_next'));
    expect(
      tester.getRect(next).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(Scaffold)).bottom),
    );
    await tester.tap(next);
    await tester.pumpAndSettle();

    expect(find.text('0/5'), findsOneWidget);
  });

  testWidgets('persists placed cells and marks across unmount and remount', (
    tester,
  ) async {
    await pumpScreen(tester);
    final board = NanodokuBoard.forLevel(1);
    final solvedIndex = board.columns[0];
    final markCol = (board.columns[1] + 1) % board.size;
    final markIndex = board.size + markCol;

    await doubleTapCell(tester, solvedIndex);
    await tapCell(tester, markIndex);

    expect(find.byKey(ValueKey('nano_cat_$solvedIndex')), findsOneWidget);
    expect(find.byKey(ValueKey('nano_mark_$markIndex')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    await pumpScreen(tester);
    expect(find.byKey(ValueKey('nano_cat_$solvedIndex')), findsOneWidget);
    expect(find.byKey(ValueKey('nano_mark_$markIndex')), findsOneWidget);
  });

  testWidgets('region numbers toggle shows and hides region badges', (
    tester,
  ) async {
    final board = NanodokuBoard.forLevel(1);
    final controller = GameSettingsController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GameSettingsScope(
        controller: controller,
        child: const MaterialApp(home: NanodokuScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nano_region_badge_0')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('game_settings')));
    await tester.pumpAndSettle();

    final toggle = find.byKey(const ValueKey('nano_region_numbers'));
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    final badge = find.byKey(const ValueKey('nano_region_badge_0'));
    expect(badge, findsOneWidget);
    expect(
      find.descendant(
        of: badge,
        matching: find.text('${board.regions[0] + 1}'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('game_settings')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('nano_region_badge_0')), findsNothing);
  });

  testWidgets('hides Auto X and Hint after advancing past level 1', (
    tester,
  ) async {
    await pumpScreen(tester);
    expect(find.byKey(const ValueKey('nano_collection')), findsOneWidget);
    expect(find.byKey(const ValueKey('nano_records')), findsOneWidget);
    expect(find.byKey(const ValueKey('nano_premium')), findsOneWidget);
    expect(find.text('Oto X'), findsOneWidget);
    expect(find.text('İpucu'), findsOneWidget);

    final board = NanodokuBoard.forLevel(1);
    for (var row = 0; row < board.size; row++) {
      final index = row * board.size + board.columns[row];
      await doubleTapCell(tester, index);
    }
    await tester.tap(find.byKey(const ValueKey('nano_next')));
    await tester.pumpAndSettle();

    expect(find.text('Oto X'), findsNothing);
    expect(find.text('İpucu'), findsNothing);
    expect(find.byKey(const ValueKey('nano_collection')), findsOneWidget);
    expect(find.byKey(const ValueKey('nano_records')), findsOneWidget);
    expect(find.byKey(const ValueKey('nano_premium')), findsOneWidget);
  });
}
