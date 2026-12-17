import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/screens/player_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> pumpLeaderboard(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: LeaderboardScreen()));
    await tester.pumpAndSettle();
  }

  group('LeaderboardScreen score actions', () {
    testWidgets(
      'share button is present, delete moves to trash, restore returns and stays in trash until back',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'record:ADA:heart': 880,
          'hex_record:ECE:house': 520,
        });

        await pumpLeaderboard(tester);

        expect(
          find.byKey(const ValueKey('share_record:ADA:heart')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('delete_record:ADA:heart')),
          findsOneWidget,
        );
        expect(find.text('880'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('delete_record:ADA:heart')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('delete_record:ADA:heart')),
          findsNothing,
        );
        expect(find.text('880'), findsNothing);

        final prefsAfterDelete = await SharedPreferences.getInstance();
        expect(prefsAfterDelete.containsKey('record:ADA:heart'), isFalse);
        expect(prefsAfterDelete.getInt('hex_record:ECE:house'), 520);

        await tester.tap(find.byKey(const ValueKey('score_trash')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('restore_record:ADA:heart')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('restore_record:ADA:heart')),
        );
        await tester.pumpAndSettle();

        // Stays in trash page after restore.
        expect(find.byType(LeaderboardScreen), findsNothing);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(LeaderboardScreen), findsOneWidget);
        expect(
          find.byKey(const ValueKey('share_record:ADA:heart')),
          findsOneWidget,
        );
        expect(find.text('880'), findsOneWidget);

        final prefsAfterRestore = await SharedPreferences.getInstance();
        expect(prefsAfterRestore.getInt('record:ADA:heart'), 880);
        expect(prefsAfterRestore.getInt('hex_record:ECE:house'), 520);
      },
    );

    testWidgets('purge requires purge_confirm and isolates other mode', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'record:ADA:heart': 880,
        'hex_record:ECE:house': 520,
      });

      await pumpLeaderboard(tester);

      await tester.tap(find.byKey(const ValueKey('delete_record:ADA:heart')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('score_trash')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('purge_record:ADA:heart')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('purge_record:ADA:heart')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('purge_confirm')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('purge_confirm')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('purge_record:ADA:heart')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('restore_record:ADA:heart')),
        findsNothing,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('880'), findsNothing);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('record:ADA:heart'), isFalse);
      expect(prefs.getInt('hex_record:ECE:house'), 520);
    });
  });
}
