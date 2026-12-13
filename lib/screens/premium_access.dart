import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/game_audio.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import '../viewer/glb_3d_viewer.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/neon_menu_button.dart';

const _gold = Color(0xffffd374);

// This local test entitlement never authorizes a release build.
class PremiumAccess {
  static const _key = 'development_premium_v1';
  static bool read(SharedPreferences prefs) =>
      !kReleaseMode && prefs.getBool(_key) == true;

  static Future<bool> request(
    BuildContext context, {
    required bool active,
  }) async {
    if (!active) {
      final granted = await showDialog<bool>(
        context: context,
        builder: (_) => const _UnlockDialog(),
      );
      if (granted != true) return false;
      if (!context.mounted) return true;
      GameAudio.play('win_chimes');
    }
    final reduced = GameSettingsScope.of(context).reducedMotion;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Stack(
        alignment: Alignment.center,
        children: [
          _Frame(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'PREMIUM',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 22,
                    letterSpacing: 4,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 196, child: GoldenHeart(autoRotate: !reduced)),
                const Text(
                  'Altın Kalp',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'İki oyunda da tüm aşamalara erişebilirsin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xffc4dceb)),
                ),
                const SizedBox(height: 20),
                NeonMenuButton(
                  key: const ValueKey('premium_done'),
                  label: 'TAMAM',
                  icon: Icons.check_rounded,
                  highlighted: true,
                  neonColor: _gold,
                  onTap: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
          if (!active && !reduced)
            const Positioned.fill(
              child: IgnorePointer(child: ConfettiOverlay()),
            ),
        ],
      ),
    );
    return true;
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
    backgroundColor: const Color(0xff071a2c),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: _gold),
    ),
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: child,
    ),
  );
}

class _UnlockDialog extends StatefulWidget {
  const _UnlockDialog();
  @override
  State<_UnlockDialog> createState() => _UnlockDialogState();
}

class _UnlockDialogState extends State<_UnlockDialog> {
  String _code = '';
  String? _error;
  bool _busy = false;
  Future<void> _submit() async {
    if (kReleaseMode || _busy) return;
    GameFeedback.button(context);
    if (_code != '123456') {
      setState(() => _error = 'Kod hatalı. Tekrar dene.');
      return;
    }
    _busy = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (await prefs.setBool(PremiumAccess._key, true)) {
        if (mounted) Navigator.pop(context, true);
        return;
      }
    } on PlatformException {
      // Keep the dialog open so the test can be retried.
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = 'Kod kaydedilemedi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => _Frame(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.diamond_outlined, size: 38, color: _gold),
        const SizedBox(height: 8),
        const Text(
          'Premium',
          style: TextStyle(
            color: _gold,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'İlk aşamalar ücretsiz. Premium ile Nanogram’da 12, Hekzagram’da 6 yeni model açılır.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white),
        ),
        const SizedBox(height: 16),
        if (kReleaseMode)
          const Text(
            'Google Play üzerinden satın alma henüz kullanılamıyor.',
            textAlign: TextAlign.center,
          )
        else ...[
          TextField(
            key: const ValueKey('premium_code'),
            keyboardType: TextInputType.number,
            obscureText: true,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              letterSpacing: 6,
              color: Colors.white,
            ),
            decoration: InputDecoration(
              labelText: 'Geliştirme kodu',
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
            onChanged: (s) => _code = s,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 16),
          NeonMenuButton(
            key: const ValueKey('premium_submit'),
            label: 'PREMIUM’U AÇ',
            icon: Icons.lock_open_rounded,
            highlighted: true,
            neonColor: _gold,
            onTap: _submit,
          ),
        ],
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Kapat'),
        ),
      ],
    ),
  );
}
