import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/edition.dart';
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
    const key = isHexApp ? 'hex_record:ECE:house' : 'record:ADA:heart';
    const otherKey = isHexApp ? 'record:ADA:heart' : 'hex_record:ECE:house';
    const scoreText = isHexApp ? '520' : '880';
    const scoreValue = isHexApp ? 520 : 880;
    const otherValue = isHexApp ? 880 : 520;

    testWidgets(
      'share button is present, delete moves to trash, restore returns and stays in trash until back',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'record:ADA:heart': 880,
          'hex_record:ECE:house': 520,
        });

        await pumpLeaderboard(tester);

        expect(find.byKey(const ValueKey('share_$key')), findsOneWidget);
        expect(find.byKey(const ValueKey('delete_$key')), findsOneWidget);
        expect(find.text(scoreText), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('delete_$key')));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('delete_$key')), findsNothing);
        expect(find.text(scoreText), findsNothing);

        final prefsAfterDelete = await SharedPreferences.getInstance();
        expect(prefsAfterDelete.containsKey(key), isFalse);
        expect(prefsAfterDelete.getInt(otherKey), otherValue);

        await tester.tap(find.byKey(const ValueKey('score_trash')));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('restore_$key')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('restore_$key')));
        await tester.pumpAndSettle();

        // Stays in trash page after restore.
        expect(find.byType(LeaderboardScreen), findsNothing);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(LeaderboardScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('share_$key')), findsOneWidget);
        expect(find.text(scoreText), findsOneWidget);

        final prefsAfterRestore = await SharedPreferences.getInstance();
        expect(prefsAfterRestore.getInt(key), scoreValue);
        expect(prefsAfterRestore.getInt(otherKey), otherValue);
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

      await tester.tap(find.byKey(const ValueKey('delete_$key')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('score_trash')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('purge_$key')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('purge_$key')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('purge_confirm')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('purge_confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('purge_$key')), findsNothing);
      expect(find.byKey(const ValueKey('restore_$key')), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text(scoreText), findsNothing);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(key), isFalse);
      expect(prefs.getInt(otherKey), otherValue);
    });
  });
}
