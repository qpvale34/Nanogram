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
  PremiumThemeMeta(
    index: 4,
    trName: 'Buzul Mavisi',
    enName: 'Glacier Blue',
    accent: Color(0xFF8BE9FD),
    background: Color(0xFF09192C),
  ),
  PremiumThemeMeta(
    index: 5,
    trName: 'Yakut Kırmızısı',
    enName: 'Ruby Crimson',
    accent: Color(0xFFFF7A90),
    background: Color(0xFF280B16),
  ),
  PremiumThemeMeta(
    index: 6,
    trName: 'Altın Kehribar',
    enName: 'Golden Amber',
    accent: Color(0xFFFFD866),
    background: Color(0xFF201809),
  ),
  PremiumThemeMeta(
    index: 7,
    trName: 'Kobalt Okyanus',
    enName: 'Cobalt Ocean',
    accent: Color(0xFF8FA8FF),
    background: Color(0xFF0B1230),
  ),
];

class PremiumAccess {
  const PremiumAccess(this.save);

  final Campaign save;

  String get _prefix => 'nanodoku_premium:${save.key}:';
  String get _activeKey => '${_prefix}active';
  String get _themeKey => '${_prefix}theme';
  String get _hideTimerKey => '${_prefix}hide_timer';
  String get _maskKey => '${_prefix}mask';
  String get _skinKey => '${_prefix}skin';

  static const playKey = 'nanodoku_shop:play';
  static final testChanges = ValueNotifier<int>(0);
  String get _testKey => '${_prefix}simulated';
  bool has(String id) =>
      (save.prefs.getStringList(playKey) ?? const []).contains(id) ||
      (!kReleaseMode &&
          (save.prefs.getStringList(_testKey) ?? const []).contains(id));

  bool get active =>
      has('nano_bundle_0') ||
      (!kReleaseMode && (save.prefs.getBool(_activeKey) ?? false));
  bool ownsMask(int i) => i == 0 || active || has('nano_mask_$i');
  bool ownsSkin(int i) => i <= 1 || active || has('nano_skin_$i');
  bool ownsTheme(int i) => i == 0 || active || has('nano_theme_$i');
  bool get ownsTimer => active || has('nano_timer_1');

  Future<bool> simulate(String id) async {
    if (kReleaseMode || active || has(id)) return false;
    final saved = await save.prefs.setStringList(_testKey, [
      ...?save.prefs.getStringList(_testKey),
      id,
    ]);
    if (saved) testChanges.value++;
    return saved;
  }

  void resetTests() {
    if (kReleaseMode) return;
    save.prefs.remove(_testKey);
    deactivate();
  }

  int get themeIndex {
    final raw = save.prefs.getInt(_themeKey) ?? 0;
    if (raw < 0 || raw >= premiumThemes.length || !ownsTheme(raw)) return 0;
    return raw;
  }

  PremiumThemeMeta get _theme => premiumThemes[themeIndex];

  Color get accent => _theme.accent;

  Color get background => _theme.background;

  bool get hideTimer =>
      ownsTimer && (save.prefs.getBool(_hideTimerKey) ?? false);

  int get mask {
    final raw = save.prefs.getInt(_maskKey) ?? 0;
    if (raw < 0 || raw > 7 || !ownsMask(raw)) return 0;
    return raw;
  }

  int get skin {
    final raw = save.prefs.getInt(_skinKey) ?? 0;
    if (raw < 0 || raw > 4) return 0;
    if (!ownsSkin(raw)) return 0;
    return raw;
  }

  bool activate(String code) {
    if (!kReleaseMode) {
      if (code.trim() == '123456') {
        save.prefs.setBool(_activeKey, true);
        testChanges.value++;
        return true;
      }
    }
    return false;
  }

  void deactivate() {
    save.prefs.setBool(_activeKey, false);
    testChanges.value++;
  }

  void setTheme(int index) {
    if (!ownsTheme(index)) return;
    final clamped = index.clamp(0, premiumThemes.length - 1);
    save.prefs.setInt(_themeKey, clamped);
  }

  void setHideTimer(bool value) {
    if (!ownsTimer) return;
    save.prefs.setBool(_hideTimerKey, value);
  }

  void setMask(int id) {
    if (id < 0 || id > 7) return;
    if (!ownsMask(id)) return;
    save.prefs.setInt(_maskKey, id);
  }

  void setSkin(int id) {
    if (id < 0 || id > 4) return;
    if (!ownsSkin(id)) return;
    save.prefs.setInt(_skinKey, id);
  }

  void resetToOriginal() {
    save.prefs.setInt(_themeKey, 0);
    save.prefs.setBool(_hideTimerKey, false);
    save.prefs.setInt(_maskKey, 0);
    save.prefs.setInt(_skinKey, 0);
  }
}
