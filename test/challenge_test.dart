import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/screens/challenge_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('ChallengeScreen renders sprint mode at 360x640', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: ChallengeScreen(player: 'TestPlayer', mode: ChallengeMode.sprint),
      ),
    );
    await tester.pump();

    expect(find.text('Maden Sprinti'), findsWidgets);
    expect(find.text('Başla'), findsOneWidget);

    await tester.tap(find.text('Başla'));
    await tester.pump();

    expect(find.text('HEDEF MADEN'), findsOneWidget);
    expect(find.text('45s'), findsOneWidget);
  });

  testWidgets('ChallengeScreen renders memory mode at 360x640', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: ChallengeScreen(player: 'TestPlayer', mode: ChallengeMode.memory),
      ),
    );
    await tester.pump();

    expect(find.text('Maden Hafızası'), findsWidgets);
    expect(find.text('Başla'), findsOneWidget);

    await tester.tap(find.text('Başla'));
    await tester.pump();

    expect(find.text('3/3'), findsOneWidget);
    expect(find.text('İzle...'), findsOneWidget);

    for (int i = 0; i < 35; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Sıra Sende!'), findsOneWidget);
  });
}
