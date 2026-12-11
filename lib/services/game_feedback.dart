import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../settings/game_settings.dart';
import 'game_audio.dart';

class GameFeedback {
  GameFeedback._();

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
