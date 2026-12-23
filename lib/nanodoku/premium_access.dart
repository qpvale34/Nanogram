import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:reklam_getirisi_uygulamasi/l10n/language.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';

class PremiumThemeMeta {
  const PremiumThemeMeta({
    required this.index,
    required this.trName,
    required this.enName,
    required this.accent,
    required this.background,
  });

  final int index;
  final String trName;
  final String enName;
  final Color accent;
  final Color background;

  String name(BuildContext context) => context.tr(trName, enName);
}

const List<PremiumThemeMeta> premiumThemes = [
  PremiumThemeMeta(
    index: 0,
    trName: 'Orijinal',
    enName: 'Original',
    accent: Color(0xFF79EAD8),
    background: Color(0xFF071524),
  ),
  PremiumThemeMeta(
    index: 1,
    trName: 'Aurora Yeşili',
    enName: 'Aurora Green',
    accent: Color(0xFF7BF3AE),
    background: Color(0xFF072822),
  ),
  PremiumThemeMeta(
    index: 2,
    trName: 'Menekşe',
    enName: 'Violet',
    accent: Color(0xFFD1ABFF),
    background: Color(0xFF1D1037),
  ),
  PremiumThemeMeta(
    index: 3,
    trName: 'Gün Batımı',
    enName: 'Sunset',
    accent: Color(0xFFFFB774),
    background: Color(0xFF36162A),
  ),
];

class PremiumAccess {
  const PremiumAccess(this.save);

  final Campaign save;

  String get _prefix => 'nanodoku_premium:${save.key}:';
  String get _activeKey => '${_prefix}active';
  String get _themeKey => '${_prefix}theme';
  String get _hideTimerKey => '${_prefix}hide_timer';
  String get _showTrailKey => '${_prefix}show_trail';
  String get _maskKey => '${_prefix}mask';
  String get _skinKey => '${_prefix}skin';

  bool get active {
    if (kReleaseMode) return false;
    return save.prefs.getBool(_activeKey) ?? false;
  }

  int get themeIndex {
    if (!active) return 0;
    final raw = save.prefs.getInt(_themeKey) ?? 0;
    if (raw < 0 || raw >= premiumThemes.length) return 0;
    return raw;
  }

  PremiumThemeMeta get _theme => premiumThemes[themeIndex];

  Color get accent => _theme.accent;

  Color get background => _theme.background;

  bool get hideTimer => active && (save.prefs.getBool(_hideTimerKey) ?? false);

  bool get showTrail => active && (save.prefs.getBool(_showTrailKey) ?? false);

  int get mask {
    if (!active) return 0;
    final raw = save.prefs.getInt(_maskKey) ?? 0;
    if (raw < 0 || raw > 4) return 0;
    return raw;
  }

  int get skin {
    final raw = save.prefs.getInt(_skinKey) ?? 0;
    if (raw < 0 || raw > 4) return 0;
    if (raw >= 2 && !active) return 0;
    return raw;
  }

  bool activate(String code) {
    if (!kReleaseMode) {
      if (code.trim() == '123456') {
        save.prefs.setBool(_activeKey, true);
        return true;
      }
    }
    return false;
  }

  void deactivate() {
    save.prefs.setBool(_activeKey, false);
  }

  void setTheme(int index) {
    if (!active) return;
    final clamped = index.clamp(0, premiumThemes.length - 1);
    save.prefs.setInt(_themeKey, clamped);
  }

  void setHideTimer(bool value) {
    if (!active) return;
    save.prefs.setBool(_hideTimerKey, value);
  }

  void setShowTrail(bool value) {
    if (!active) return;
    save.prefs.setBool(_showTrailKey, value);
  }

  void setMask(int id) {
    if (id < 0 || id > 4) return;
    if (id > 0 && !active) return;
    save.prefs.setInt(_maskKey, id);
  }

  void setSkin(int id) {
    if (id < 0 || id > 4) return;
    if (id >= 2 && !active) return;
    save.prefs.setInt(_skinKey, id);
  }

  void resetToOriginal() {
    save.prefs.setInt(_themeKey, 0);
    save.prefs.setBool(_hideTimerKey, false);
    save.prefs.setBool(_showTrailKey, false);
    save.prefs.setInt(_maskKey, 0);
    save.prefs.setInt(_skinKey, 0);
  }
}
