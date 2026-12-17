import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/services/game_feedback.dart';
import 'package:reklam_getirisi_uygulamasi/settings/game_settings.dart';

void main() {
  for (final menu in [false, true]) {
    for (final game in [false, true]) {
      testWidgets('Haptic channel: menu=$menu, game=$game', (tester) async {
        final calls = <String?>[];
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform, (
          call,
        ) async {
          if (call.method == 'HapticFeedback.vibrate') {
            calls.add(call.arguments as String?);
          }
          return null;
        });
        // Resolve concurrent sound requests inside this test's fake clock.
        messenger.setMockMethodCallHandler(
          const MethodChannel('com.nanogram3d.app/game_audio'),
          (call) async => null,
        );
        final settings = GameSettingsController()
          ..value = GameSettings(
            menuHapticsEnabled: menu,
            hapticsEnabled: game,
          );
        addTearDown(settings.dispose);
        await tester.pumpWidget(
          GameSettingsScope(
            controller: settings,
            child: const SizedBox.shrink(),
          ),
        );
        final context = tester.element(find.byType(SizedBox));
        final press = GameFeedback.button(context);
        await tester.pump();
        await press;
        expect(calls, [if (menu) 'HapticFeedbackType.selectionClick']);
        calls.clear();
        final block = GameFeedback.block(context);
        GameFeedback.confirmPlacement(context);
        GameFeedback.rejectPlacement(context);
        await tester.pump();
        await block;
        expect(calls, [
          if (game) ...[
            'HapticFeedbackType.lightImpact',
            'HapticFeedbackType.lightImpact',
            'HapticFeedbackType.heavyImpact',
          ],
        ]);
      });
    }
  }
}
