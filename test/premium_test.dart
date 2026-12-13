import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reklam_getirisi_uygulamasi/main.dart';
import 'package:reklam_getirisi_uygulamasi/viewer/glb_3d_viewer.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/confetti_overlay.dart';

void main() {
  testWidgets(
    'Premium opens via menu_premium, rejects wrong code, accepts 123456 with GoldenHeart, ConfettiOverlay, and premium_done',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('menu_premium')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('premium_code')), findsOneWidget);
      expect(find.byKey(const ValueKey('premium_submit')), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('premium_code')),
        '000000',
      );
      await tester.tap(find.byKey(const ValueKey('premium_submit')));
      await tester.pump();
      expect(find.byType(GoldenHeart), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('premium_code')),
        '123456',
      );
      await tester.tap(find.byKey(const ValueKey('premium_submit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(GoldenHeart), findsOneWidget);
      expect(find.byType(ConfettiOverlay), findsOneWidget);
      expect(find.byKey(const ValueKey('premium_done')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('premium_done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('premium_done')), findsNothing);
      expect(find.text('PREMIUM AKTİF'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pumpAndSettle();
      expect(find.text('PREMIUM AKTİF'), findsOneWidget);
    },
  );
}
