import 'package:flutter/services.dart';

class GameAudio {
  GameAudio._();

  static const MethodChannel _channel = MethodChannel(
    'com.nanogram3d.app/game_audio',
  );

  static Future<void> play(String cue) async {
    try {
      await _channel.invokeMethod<void>('play', {'cue': cue});
    } on MissingPluginException {
      // Safe no-op when platform plugin is unavailable (e.g. tests, non-Android).
    } on PlatformException {
      // Ignore platform audio errors to keep gameplay uninterrupted.
    }
  }

  static Future<void> configure({
    required double effects,
    required double ambience,
    required bool playing,
    String track = 'game',
    double speed = 1.0,
  }) async {
    try {
      await _channel.invokeMethod<void>('configure', {
        'effects': effects.clamp(0.0, 1.0),
        'ambience': ambience.clamp(0.0, 1.0),
        'playing': playing,
        'track': track,
        'speed': speed.clamp(1.0, 1.12),
      });
    } on MissingPluginException {
      // Safe no-op when platform plugin is unavailable (e.g. tests, non-Android).
    } on PlatformException {
      // Ignore platform audio errors to keep gameplay uninterrupted.
    }
  }
}
