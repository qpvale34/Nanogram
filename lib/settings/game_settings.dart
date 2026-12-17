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

enum PlacementStyle { drop, grow, spiral }

@immutable
class GameSettings {
  const GameSettings({
    this.english = false,
    this.effectsVolume = 0.8,
    this.menuMusicVolume = 0.45,
    this.musicVolume = 0.5,
    this.menuHapticsEnabled = true,
    this.hapticsEnabled = true,
    this.reducedMotion = false,
    this.swipeFill = true,
    this.autoRotatePreview = true,
    this.placementStyle = PlacementStyle.drop,
    this.accent = GameAccent.gold,
    this.hexSlots = false,
    this.hexBoardWire = false,
  });

  final bool english;
  final double effectsVolume;
  final double menuMusicVolume;
  final double musicVolume;
  final bool menuHapticsEnabled;
  final bool hapticsEnabled;
  final bool reducedMotion;
  final bool swipeFill;
  final bool autoRotatePreview;
  final PlacementStyle placementStyle;
  final GameAccent accent;
  final bool hexSlots;
  final bool hexBoardWire;

  GameSettings copyWith({
    bool? english,
    double? effectsVolume,
    double? menuMusicVolume,
    double? musicVolume,
    bool? menuHapticsEnabled,
    bool? hapticsEnabled,
    bool? reducedMotion,
    bool? swipeFill,
    bool? autoRotatePreview,
    PlacementStyle? placementStyle,
    GameAccent? accent,
    bool? hexSlots,
    bool? hexBoardWire,
  }) {
    return GameSettings(
      english: english ?? this.english,
      effectsVolume: effectsVolume ?? this.effectsVolume,
      menuMusicVolume: menuMusicVolume ?? this.menuMusicVolume,
      musicVolume: musicVolume ?? this.musicVolume,
      menuHapticsEnabled: menuHapticsEnabled ?? this.menuHapticsEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      swipeFill: swipeFill ?? this.swipeFill,
      autoRotatePreview: autoRotatePreview ?? this.autoRotatePreview,
      placementStyle: placementStyle ?? this.placementStyle,
      accent: accent ?? this.accent,
      hexSlots: hexSlots ?? this.hexSlots,
      hexBoardWire: hexBoardWire ?? this.hexBoardWire,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GameSettings &&
        other.english == english &&
        other.effectsVolume == effectsVolume &&
        other.menuMusicVolume == menuMusicVolume &&
        other.musicVolume == musicVolume &&
        other.menuHapticsEnabled == menuHapticsEnabled &&
        other.hapticsEnabled == hapticsEnabled &&
        other.reducedMotion == reducedMotion &&
        other.swipeFill == swipeFill &&
        other.autoRotatePreview == autoRotatePreview &&
        other.placementStyle == placementStyle &&
        other.accent == accent &&
        other.hexSlots == hexSlots &&
        other.hexBoardWire == hexBoardWire;
  }

  @override
  int get hashCode => Object.hash(
    english,
    effectsVolume,
    menuMusicVolume,
    musicVolume,
    menuHapticsEnabled,
    hapticsEnabled,
    reducedMotion,
    swipeFill,
    autoRotatePreview,
    placementStyle,
    accent,
    hexSlots,
    hexBoardWire,
  );
}

class GameSettingsController extends ValueNotifier<GameSettings> {
  GameSettingsController([super.value = const GameSettings()]);

  static const _kEffectsVolumeKey = 'settings_effects_volume';
  static const _kMenuMusicVolumeKey = 'settings_menu_music_volume';
  static const _kMusicVolumeKey = 'settings_music_volume';
  static const _kMenuHapticsKey = 'settings_menu_haptics_enabled';
  static const _kHapticsKey = 'settings_haptics_enabled';
  static const _kSwipeFillKey = 'settings_swipe_fill';
  static const _kAutoRotatePreviewKey = 'settings_auto_rotate_preview';
  static const _kReducedMotionKey = 'settings_reduced_motion';
  static const _kAccentKey = 'settings_accent';
  static const _kHexSlotsKey = 'settings_hex_slots';
  static const _kHexBoardWireKey = 'settings_hex_board_wire';

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final effects = prefs.getDouble(_kEffectsVolumeKey);
      final menuMusic = prefs.getDouble(_kMenuMusicVolumeKey);
      final music = prefs.getDouble(_kMusicVolumeKey);
      final menuHaptics = prefs.getBool(_kMenuHapticsKey);
      final haptics = prefs.getBool(_kHapticsKey);
      final reducedMotion = prefs.getBool(_kReducedMotionKey);
      final accentName = prefs.getString(_kAccentKey);
      final accent = GameAccent.values.firstWhere(
        (a) => a.name == accentName,
        orElse: () => value.accent,
      );

      value = value.copyWith(
        english: prefs.getString('settings_language') == 'en',
        effectsVolume: effects?.clamp(0.0, 1.0),
        menuMusicVolume:
            menuMusic?.clamp(0.0, 1.0) ?? const GameSettings().menuMusicVolume,
        musicVolume: music?.clamp(0.0, 1.0),
        menuHapticsEnabled: menuHaptics,
        hapticsEnabled: haptics,
        reducedMotion: reducedMotion,
        swipeFill: prefs.getBool(_kSwipeFillKey),
        autoRotatePreview: prefs.getBool(_kAutoRotatePreviewKey),
        placementStyle: PlacementStyle.values
            .where((s) => s.name == prefs.getString('placement_style'))
            .firstOrNull,
        accent: accent,
        hexSlots: prefs.getBool(_kHexSlotsKey),
        hexBoardWire: prefs.getBool(_kHexBoardWireKey),
      );
    } catch (_) {
      value = value.copyWith(
        menuMusicVolume: const GameSettings().menuMusicVolume,
      );
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('settings_language', value.english ? 'en' : 'tr');
      await prefs.setDouble(_kEffectsVolumeKey, value.effectsVolume);
      await prefs.setDouble(_kMenuMusicVolumeKey, value.menuMusicVolume);
      await prefs.setDouble(_kMusicVolumeKey, value.musicVolume);
      await prefs.setBool(_kMenuHapticsKey, value.menuHapticsEnabled);
      await prefs.setBool(_kHapticsKey, value.hapticsEnabled);
      await prefs.setBool(_kReducedMotionKey, value.reducedMotion);
      await prefs.setBool(_kSwipeFillKey, value.swipeFill);
      await prefs.setBool(_kAutoRotatePreviewKey, value.autoRotatePreview);
      await prefs.setString('placement_style', value.placementStyle.name);
      await prefs.setString(_kAccentKey, value.accent.name);
      await prefs.setBool(_kHexSlotsKey, value.hexSlots);
      await prefs.setBool(_kHexBoardWireKey, value.hexBoardWire);
    } catch (_) {
      // Ignore storage errors in restricted/test environments.
    }
  }

  void setEnglish(bool enabled) {
    if (enabled == value.english) return;
    value = value.copyWith(english: enabled);
    _save();
  }

  void setEffectsVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0);
    if (clamped == value.effectsVolume) return;
    value = value.copyWith(effectsVolume: clamped);
    _save();
  }

  void setMenuMusicVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0);
    if (clamped == value.menuMusicVolume) return;
    value = value.copyWith(menuMusicVolume: clamped);
    _save();
  }

  void setMusicVolume(double volume) {
    final clamped = volume.clamp(0.0, 1.0);
    if (clamped == value.musicVolume) return;
    value = value.copyWith(musicVolume: clamped);
    _save();
  }

  void setMenuHapticsEnabled(bool enabled) {
    if (enabled == value.menuHapticsEnabled) return;
    value = value.copyWith(menuHapticsEnabled: enabled);
    _save();
  }

  void setHapticsEnabled(bool enabled) {
    if (enabled == value.hapticsEnabled) return;
    value = value.copyWith(hapticsEnabled: enabled);
    _save();
  }

  void setPlacementStyle(PlacementStyle style) {
    value = value.copyWith(placementStyle: style);
    _save();
  }

  void setSwipeFill(bool enabled) {
    if (enabled == value.swipeFill) return;
    value = value.copyWith(swipeFill: enabled);
    _save();
  }

  void setAutoRotatePreview(bool enabled) {
    if (enabled == value.autoRotatePreview) return;
    value = value.copyWith(autoRotatePreview: enabled);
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

  void setHexSlots(bool enabled) {
    if (enabled == value.hexSlots) return;
    value = value.copyWith(hexSlots: enabled);
    _save();
  }

  void setHexBoardWire(bool enabled) {
    if (enabled == value.hexBoardWire) return;
    value = value.copyWith(hexBoardWire: enabled);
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
