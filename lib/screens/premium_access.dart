import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/language.dart';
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
      final granted = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(builder: (_) => const _UnlockPage()),
      );
      if (granted != true) return false;
      if (!context.mounted) return true;
      GameAudio.play('win_chimes');
    } else {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const _ActivePremiumPage()),
      );
      return true;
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
                Text(
                  ctx.tr('Altın Kalp', 'Golden Heart'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  ctx.tr(
                    'İki oyunda da tüm aşamalara erişebilirsin.',
                    'You can access all stages in both games.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xffc4dceb)),
                ),
                const SizedBox(height: 20),
                NeonMenuButton(
                  key: const ValueKey('premium_done'),
                  label: ctx.tr('TAMAM', 'OK'),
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

class _PremiumScaffold extends StatelessWidget {
  const _PremiumScaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff07132c),
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      foregroundColor: Colors.white,
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2),
      ),
    ),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _BenefitsCard extends StatelessWidget {
  const _BenefitsCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xff0b1c40),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _gold.withValues(alpha: 0.45)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('Premium Avantajları', 'Premium Benefits'),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _gold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 12),
        _BenefitRow(
          icon: Icons.block_rounded,
          title: context.tr('Reklamsız oyun', 'Ad-free gameplay'),
          text: context.tr(
            'Her iki oyunda da reklam gösterilmez.',
            'No ads are shown in either game.',
          ),
        ),
        const SizedBox(height: 10),
        _BenefitRow(
          icon: Icons.grid_on_rounded,
          title: 'Nanogram 3D',
          text: context.tr(
            '2–5. aşamalarda 12 ek model.',
            '12 extra models across stages 2–5.',
          ),
        ),
        const SizedBox(height: 10),
        _BenefitRow(
          icon: Icons.hexagon_outlined,
          title: 'Hekzagram 3D',
          text: context.tr(
            '2–5. aşamalarda ilerledikçe 12 ek model açılır.',
            '12 extra models unlock as you progress through stages 2–5.',
          ),
        ),
      ],
    ),
  );
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.text,
  });
  final String title;

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: _gold),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              text,
              style: const TextStyle(
                color: Color(0xffbad4e8),
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ActivePremiumPage extends StatelessWidget {
  const _ActivePremiumPage();

  @override
  Widget build(BuildContext context) => _PremiumScaffold(
    title: 'Premium',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 112, child: GoldenHeart(autoRotate: false)),
        const SizedBox(height: 12),
        Text(
          context.tr('PREMIUM AKTİF', 'PREMIUM ACTIVE'),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: _gold,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr(
            'Tüm premium özellikler bu cihazda açık.',
            'All premium features are unlocked on this device.',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 20),
        const _BenefitsCard(),
        const SizedBox(height: 24),
        NeonMenuButton(
          key: const ValueKey('premium_done'),
          label: context.tr('TAMAM', 'OK'),
          icon: Icons.check_rounded,
          highlighted: true,
          neonColor: _gold,
          onTap: () => Navigator.pop(context),
        ),
      ],
    ),
  );
}

class _UnlockPage extends StatefulWidget {
  const _UnlockPage();
  @override
  State<_UnlockPage> createState() => _UnlockPageState();
}

class _UnlockPageState extends State<_UnlockPage> {
  String _code = '';
  String? _error;
  bool _busy = false;
  Future<void> _submit() async {
    if (kReleaseMode || _busy) return;
    GameFeedback.button(context);
    if (_code != '123456') {
      setState(
        () => _error = context.tr(
          'Kod hatalı. Tekrar dene.',
          'Invalid code. Try again.',
        ),
      );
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
        _error = context.tr('Kod kaydedilemedi.', 'Could not save code.');
      });
    }
  }

  @override
  Widget build(BuildContext context) => _PremiumScaffold(
    title: 'Premium',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          height: 82,
          child: TrophyThumbnail(assetPath: 'assets/models/crown_trophy.glb'),
        ),
        const SizedBox(height: 12),
        const Text(
          'PREMIUM',
          style: TextStyle(
            color: _gold,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 16),
        const _BenefitsCard(),
        const SizedBox(height: 20),
        if (kReleaseMode)
          Text(
            context.tr(
              'Google Play üzerinden satın alma henüz kullanılamıyor.',
              'Purchases via Google Play are not available yet.',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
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
              labelText: context.tr('Geliştirme kodu', 'Development code'),
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
            onChanged: (s) => _code = s,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 16),
          NeonMenuButton(
            key: const ValueKey('premium_submit'),
            label: context.tr('PREMIUM’U AÇ', 'UNLOCK PREMIUM'),
            icon: Icons.lock_open_rounded,
            highlighted: true,
            neonColor: _gold,
            onTap: _submit,
          ),
        ],
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.tr('Kapat', 'Close')),
        ),
      ],
    ),
  );
}
