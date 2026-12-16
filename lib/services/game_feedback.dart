import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../settings/game_settings.dart';
import 'game_audio.dart';

class GameFeedback {
  GameFeedback._();

  static final _sinceSnap = Stopwatch();

  static void stroke(BuildContext context) {
    if (_sinceSnap.isRunning && _sinceSnap.elapsedMilliseconds < 80) return;
    _sinceSnap
      ..reset()
      ..start();
    confirmPlacement(context);
  }

  static void beginPlacement(BuildContext context) {
    block(context);
    GameAudio.play('placement_suspense');
  }

  static void confirmPlacement(BuildContext context) {
    GameAudio.play('snap');
    if (GameSettingsScope.of(context).hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  static void rejectPlacement(BuildContext context) {
    GameAudio.play('fail_explosion');
    if (GameSettingsScope.of(context).hapticsEnabled) {
      HapticFeedback.heavyImpact();
    }
  }

  static Future<void> button(BuildContext context) async {
    final settings = GameSettingsScope.of(context);
    if (settings.menuHapticsEnabled) {
      await HapticFeedback.selectionClick();
    }
    await GameAudio.play('menu_click');
  }

  static Future<void> block(BuildContext context) async {
    final settings = GameSettingsScope.of(context);
    if (settings.hapticsEnabled) {
      await HapticFeedback.lightImpact();
    }
  }
}
