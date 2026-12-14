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
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('menu_premium')));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(Scaffold).last), const Size(360, 640));
      expect(find.text('Premium Avantajları'), findsOneWidget);
      expect(find.text('Reklamsız oyun'), findsOneWidget);
      expect(find.text('2–5. aşamalarda 12 ek model.'), findsOneWidget);
      expect(
        find.text('2. ve 3. aşamalarda ilerledikçe 6 ek model açılır.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('premium_code')), findsOneWidget);
      expect(find.byKey(const ValueKey('premium_submit')), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('premium_code')),
        '000000',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('premium_submit')));
      await tester.tap(find.byKey(const ValueKey('premium_submit')));
      await tester.pump();
      expect(find.text('Kod hatalı. Tekrar dene.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('premium_code')),
        '123456',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('premium_submit')));
      await tester.tap(find.byKey(const ValueKey('premium_submit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(GoldenHeart), findsOneWidget);
      expect(find.byType(ConfettiOverlay), findsOneWidget);
      expect(find.byKey(const ValueKey('premium_done')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('premium_done')));
      await tester.tap(find.byKey(const ValueKey('premium_done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('premium_done')), findsNothing);
      expect(find.text('PREMIUM AKTİF'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const Nanogram3DApp());
      await tester.pumpAndSettle();
      expect(find.text('PREMIUM AKTİF'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('menu_premium')));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(Scaffold).last), const Size(360, 640));
      expect(find.text('PREMIUM AKTİF'), findsOneWidget);
      expect(find.text('Premium Avantajları'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('premium_done')));
      await tester.tap(find.byKey(const ValueKey('premium_done')));
      await tester.pumpAndSettle();
    },
  );
}
