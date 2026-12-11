import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum GameAccent {
  gold('Altın', Color(0xFFD4AF37)),
  sapphire('Safir', Color(0xFF38BDF8)),
  emerald('Zümrüt', Color(0xFF34D399)),
  ruby('Yakut', Color(0xFFF43F5E));

  const GameAccent(this.label, this.color);

  final String label;
  final Color color;
}

@immutable
class GameSettings {
  const GameSettings({
    this.effectsVolume = 0.8,
    this.musicVolume = 0.5,
    this.hapticsEnabled = true,
    this.reducedMotion = false,
    this.accent = GameAccent.gold,
  });

  final double effectsVolume;
  final double musicVolume;
  final bool hapticsEnabled;
  final bool reducedMotion;
  final GameAccent accent;

  GameSettings copyWith({
    double? effectsVolume,
    double? musicVolume,
    bool? hapticsEnabled,
    bool? reducedMotion,
    GameAccent? accent,
  }) {
    return GameSettings(
      effectsVolume: effectsVolume ?? this.effectsVolume,
      musicVolume: musicVolume ?? this.musicVolume,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      accent: accent ?? this.accent,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GameSettings &&
        other.effectsVolume == effectsVolume &&
        other.musicVolume == musicVolume &&
        other.hapticsEnabled == hapticsEnabled &&
        other.reducedMotion == reducedMotion &&
        other.accent == accent;
  }

  @override
  int get hashCode => Object.hash(
    effectsVolume,
    musicVolume,
    hapticsEnabled,
    reducedMotion,
    accent,
  );
}

class GameSettingsController extends ValueNotifier<GameSettings> {
  GameSettingsController([super.value = const GameSettings()]);

  static const _kEffectsVolumeKey = 'settings_effects_volume';
  static const _kMusicVolumeKey = 'settings_music_volume';
  static const _kHapticsKey = 'settings_haptics_enabled';
  static const _kReducedMotionKey = 'settings_reduced_motion';
  static const _kAccentKey = 'settings_accent';

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final effects = prefs.getDouble(_kEffectsVolumeKey);
      final music = prefs.getDouble(_kMusicVolumeKey);
      final haptics = prefs.getBool(_kHapticsKey);
      final reducedMotion = prefs.getBool(_kReducedMotionKey);
      final accentName = prefs.getString(_kAccentKey);
      final accent = GameAccent.values.firstWhere(
        (a) => a.name == accentName,
        orElse: () => value.accent,
      );

      value = value.copyWith(
        effectsVolume: effects?.clamp(0.0, 1.0),
        musicVolume: music?.clamp(0.0, 1.0),
        hapticsEnabled: haptics,
        reducedMotion: reducedMotion,
        accent: accent,
      );
    } catch (_) {
      // Ignore storage errors in restricted/test environments.
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kEffectsVolumeKey, value.effectsVolume);
      await prefs.setDouble(_kMusicVolumeKey, value.musicVolume);
      await prefs.setBool(_kHapticsKey, value.hapticsEnabled);
      await prefs.setBool(_kReducedMotionKey, value.reducedMotion);
      await prefs.setString(_kAccentKey, value.accent.name);
    } catch (_) {
      // Ignore storage errors in restricted/test environments.
    }
  }

  void setEffectsVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0);
    if (clamped == value.effectsVolume) return;
    value = value.copyWith(effectsVolume: clamped);
    _save();
  }

  void setMusicVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0);
    if (clamped == value.musicVolume) return;
    value = value.copyWith(musicVolume: clamped);
    _save();
  }

  void setHapticsEnabled(bool enabled) {
    if (enabled == value.hapticsEnabled) return;
    value = value.copyWith(hapticsEnabled: enabled);
    _save();
  }

  void setReducedMotion(bool enabled) {
    if (enabled == value.reducedMotion) return;
    value = value.copyWith(reducedMotion: enabled);
    _save();
  }

  void setAccent(GameAccent accent) {
    if (accent == value.accent) return;
    value = value.copyWith(accent: accent);
    _save();
  }

  void resetDefaults() {
    value = const GameSettings();
    _save();
  }
}

class GameSettingsScope extends InheritedNotifier<GameSettingsController> {
  const GameSettingsScope({
    super.key,
    required GameSettingsController controller,
    required super.child,
  }) : super(notifier: controller);

  static GameSettings of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<GameSettingsScope>();
    return scope?.notifier?.value ?? const GameSettings();
  }

  static GameSettingsController controllerOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<GameSettingsScope>();
    assert(scope != null, 'GameSettingsScope not found in widget tree.');
    return scope!.notifier!;
  }
}
