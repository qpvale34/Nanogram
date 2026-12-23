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

  void resetToOriginal() {
    save.prefs.setInt(_themeKey, 0);
    save.prefs.setBool(_hideTimerKey, false);
    save.prefs.setBool(_showTrailKey, false);
  }
}

class PremiumPage extends StatefulWidget {
  const PremiumPage(this.save, {super.key});

  final Campaign save;

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  late final PremiumAccess _access;
  final TextEditingController _codeController = TextEditingController();
  String? _codeError;

  @override
  void initState() {
    super.initState();
    _access = PremiumAccess(widget.save);
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _tryActivate() {
    FocusScope.of(context).unfocus();
    final ok = _access.activate(_codeController.text);
    setState(() {
      if (ok) {
        _codeError = null;
        _codeController.clear();
      } else {
        _codeError = context.tr('Geçersiz kod', 'Invalid code');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = _access.active;
    final theme = premiumThemes[_access.themeIndex];
    final accent = _access.accent;
    final background = _access.background;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(context.tr('Nanodoku Premium', 'Nanodoku Premium')),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildPreviewCard(context, active, theme, accent, background),
                  if (!kReleaseMode && !active) ...[
                    const SizedBox(height: 12),
                    _buildDevCard(context, active, accent),
                  ],
                  const SizedBox(height: 12),
                  _buildCustomizationCard(context, active, accent),
                  const SizedBox(height: 12),
                  _buildWingPerkCard(context, accent),
                  const SizedBox(height: 12),
                  _buildBillingCard(context),
                  if (!kReleaseMode && active) ...[
                    const SizedBox(height: 12),
                    _buildDevCard(context, active, accent),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewCard(
    BuildContext context,
    bool active,
    PremiumThemeMeta theme,
    Color accent,
    Color background,
  ) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  active ? Icons.workspace_premium : Icons.lock_outline,
                  color: accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('Canlı Önizleme', 'Live Preview'),
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Chip(
                  label: Text(
                    active
                        ? context.tr('Aktif', 'Active')
                        : context.tr('Kilitli', 'Locked'),
                  ),
                  backgroundColor: accent.withValues(alpha: 0.14),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _access.showTrail ? Icons.auto_awesome : Icons.view_in_ar,
                      color: const Color(0xff071524),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          theme.name(context),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_access.hideTimer ? context.tr('Süre gizli', 'Timer hidden') : context.tr('Süre görünür', 'Timer visible')} • ${_access.showTrail ? context.tr('3D parıltı açık', '3D sparkles on') : context.tr('3D parıltı kapalı', '3D sparkles off')}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWingPerkCard(BuildContext context, Color accent) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.15),
          child: Icon(Icons.auto_awesome_rounded, color: accent),
        ),
        title: Text(
          context.tr('Özel Kanat Ayrıcalığı', 'Exclusive Wing Perk'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          context.tr(
            'Özel kanat rozeti, 3D sahnede parıltı izi, özel temalar ve süresiz zen modu.',
            'Exclusive wing badge, 3D scene sparkle trail, custom themes, and timer-free zen mode.',
          ),
        ),
      ),
    );
  }

  Widget _buildCustomizationCard(
    BuildContext context,
    bool active,
    Color accent,
  ) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('Tema ve Görünüm', 'Theme & Appearance'),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in premiumThemes)
                  ChoiceChip(
                    key: ValueKey('nano_theme_${t.index}'),
                    label: Text(t.name(context)),
                    selected: _access.themeIndex == t.index,
                    selectedColor: t.accent.withValues(alpha: 0.25),
                    onSelected: active
                        ? (_) => setState(() => _access.setTheme(t.index))
                        : null,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('Süreyi Gizle', 'Hide Timer')),
              value: _access.hideTimer,
              onChanged: active
                  ? (v) => setState(() => _access.setHideTimer(v))
                  : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.tr('3D Sahne Parıltısı', '3D Scene Sparkles'),
              ),
              value: _access.showTrail,
              onChanged: active
                  ? (v) => setState(() => _access.setShowTrail(v))
                  : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: active
                    ? () => setState(() => _access.resetToOriginal())
                    : null,
                icon: const Icon(Icons.restart_alt),
                label: Text(
                  context.tr('Orijinale Sıfırla', 'Reset to Original'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBillingCard(BuildContext context) {
    final soon = context.tr('Yakında', 'Soon');
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('Google Play', 'Google Play'),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: null,
              child: Text(
                '${context.tr('Google Play ile Satın Al', 'Purchase with Google Play')} ($soon)',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: null,
              child: Text(
                '${context.tr('Satın Almayı Geri Yükle', 'Restore Purchase')} ($soon)',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDevCard(BuildContext context, bool active, Color accent) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('Geliştirici Kodu', 'Developer Code'),
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (!active)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('nano_premium_code'),
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: context.tr('Kod girin', 'Enter code'),
                        errorText: _codeError,
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _tryActivate(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    key: const ValueKey('nano_premium_activate'),
                    onPressed: _tryActivate,
                    child: Text(context.tr('Etkinleştir', 'Activate')),
                  ),
                ],
              ),
            if (active) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => setState(() => _access.deactivate()),
                child: Text(context.tr('Devre Dışı Bırak', 'Deactivate')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
