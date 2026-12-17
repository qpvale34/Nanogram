import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/services/game_feedback.dart';
import 'package:reklam_getirisi_uygulamasi/settings/game_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String?> hapticCalls;

  setUp(() {
    hapticCalls = <String?>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            hapticCalls.add(call.arguments as String?);
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<BuildContext> pumpWithSettings(
    WidgetTester tester,
    GameSettings settings,
  ) async {
    late BuildContext capturedContext;
    final controller = GameSettingsController();
    controller.value = settings;

    await tester.pumpWidget(
      GameSettingsScope(
        controller: controller,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    return capturedContext;
  }

  group('GameFeedback haptics', () {
    testWidgets(
      'menu haptics enabled triggers selectionClick even when game haptics disabled',
      (tester) async {
        final context = await pumpWithSettings(
          tester,
          const GameSettings(menuHapticsEnabled: true, hapticsEnabled: false),
        );

        await GameFeedback.button(context);

        expect(hapticCalls, ['HapticFeedbackType.selectionClick']);
      },
    );

    testWidgets(
      'menu haptics disabled suppresses selectionClick even when game haptics enabled',
      (tester) async {
        final context = await pumpWithSettings(
          tester,
          const GameSettings(menuHapticsEnabled: false, hapticsEnabled: true),
        );

        await GameFeedback.button(context);

        expect(hapticCalls, isEmpty);
      },
    );

    testWidgets(
      'game haptics enabled triggers impacts even when menu haptics disabled',
      (tester) async {
        final context = await pumpWithSettings(
          tester,
          const GameSettings(menuHapticsEnabled: false, hapticsEnabled: true),
        );

        await GameFeedback.block(context);
        GameFeedback.confirmPlacement(context);
        GameFeedback.rejectPlacement(context);
        await tester.pump();

        expect(hapticCalls, [
          'HapticFeedbackType.lightImpact',
          'HapticFeedbackType.lightImpact',
          'HapticFeedbackType.heavyImpact',
        ]);
      },
    );

    testWidgets(
      'game haptics disabled suppresses impacts even when menu haptics enabled',
      (tester) async {
        final context = await pumpWithSettings(
          tester,
          const GameSettings(menuHapticsEnabled: true, hapticsEnabled: false),
        );

        await GameFeedback.block(context);
        GameFeedback.confirmPlacement(context);
        GameFeedback.rejectPlacement(context);
        await tester.pump();

        expect(hapticCalls, isEmpty);
      },
    );
  });
}
