import '../edition.dart';
import '../widgets/studio_collectible.dart';
import 'shop_screen.dart';

import 'package:flutter/material.dart';

import '../services/premium_pass.dart';
import '../services/studio_shop.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../l10n/language.dart';
import '../services/game_audio.dart';
import '../services/game_feedback.dart';
import '../settings/game_settings.dart';
import '../viewer/glb_3d_viewer.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/neon_menu_button.dart';

const _gold = Color(0xffffd374);

class PremiumAccess {
  static Future<bool> request(
    BuildContext context, {
    required PremiumPass pass,
  }) async {
    if (!pass.active) {
      final granted = await Navigator.of(
        context,
      ).push<bool>(MaterialPageRoute<bool>(builder: (_) => _UnlockPage(pass)));
      if (granted != true) return pass.active;
      if (!context.mounted) return true;
      await showSuccess(context, test: StudioScope.read(context).testPremium);
    } else {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const _ActivePremiumPage()),
      );
      return pass.active;
    }
    return pass.active;
  }

  static Future<void> showSuccess(
    BuildContext context, {
    bool test = false,
  }) async {
    GameAudio.play('win_chimes');
    final reduced =
        GameSettingsScope.of(context).reducedMotion ||
        MediaQuery.disableAnimationsOf(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => Stack(
        alignment: Alignment.center,
        children: [
          _Frame(
            child: Column(
              key: const ValueKey('premium_success'),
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
                SizedBox(
                  height: 144,
                  child: isHexApp
                      ? const StudioCollectible(item: Studio.signatureBadge)
                      : GoldenHeart(autoRotate: !reduced),
                ),
                Text(
                  test
                      ? ctx.tr('Test Premium açıldı', 'Test Premium enabled')
                      : ctx.tr('Satın alma başarılı!', 'Purchase successful!'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  ctx.tr(
                    '28 tasarım açıldı. Reklamlar ve destek istekleri kapalı.',
                    'All 28 designs unlocked. No ads or support prompts.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xffc4dceb)),
                ),
                const SizedBox(height: 10),
                Text(
                  ctx.tr('Teşekkürler!', 'Thank you!'),
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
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
          if (!reduced)
            const Positioned.fill(
              child: IgnorePointer(child: ConfettiOverlay()),
            ),
        ],
      ),
    );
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
            'Oyun sırasında reklam gösterilmez.',
            'No ads are shown.',
          ),
        ),
        const SizedBox(height: 10),
        _BenefitRow(
          icon: Icons.favorite_rounded,
          title: context.tr('Kesintisiz ilerleme', 'Uninterrupted play'),
          text: context.tr(
            'Premium süresince destek penceresi açılmaz.',
            'No support prompts during Premium.',
          ),
        ),
        const SizedBox(height: 10),
        _BenefitRow(
          icon: Icons.diamond_rounded,
          title: context.tr(
            'Kalıcı Premium paketi',
            'Permanent Premium bundle',
          ),
          text: context.tr(
            '6 sahne, 3 masa, 3 saat, 5 rozet, ${isHexApp ? 5 : 6} yoldaş ve ${isHexApp ? 6 : 5} yadigâr.',
            '6 scenes, 3 benches, 3 clocks, 5 badges, ${isHexApp ? 5 : 6} buddies and ${isHexApp ? 6 : 5} relics.',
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
  Widget build(BuildContext context) {
    final shop = StudioScope.maybeOf(context);
    return _PremiumScaffold(
      title: context.tr('PREMIUM AKTİF', 'PREMIUM ACTIVE'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            height: 128,
            child: isHexApp
                ? StudioCollectible(item: Studio.signatureBadge)
                : GoldenHeart(autoRotate: false),
          ),
          const _BenefitsCard(),
          const SizedBox(height: 14),
          if (!kReleaseMode && shop != null && shop.testPremium)
            OutlinedButton.icon(
              key: const ValueKey('test_premium_exit'),
              icon: const Icon(Icons.logout_rounded),
              label: Text(
                context.tr('Test Premium’dan çık', 'Exit test Premium'),
              ),
              onPressed: () async {
                await shop.exitTestPremium();
                if (context.mounted) Navigator.pop(context);
              },
            ),
          NeonMenuButton(
            key: const ValueKey('premium_done'),
            label: context.tr('TAMAM', 'OK'),
            icon: Icons.check_rounded,
            neonColor: _gold,
            highlighted: true,
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class _UnlockPage extends StatefulWidget {
  const _UnlockPage(this.pass);
  final PremiumPass pass;
  @override
  State<_UnlockPage> createState() => _UnlockPageState();
}

class _UnlockPageState extends State<_UnlockPage> {
  String? _error;
  bool _busy = false;
  Future<void> _buy() async {
    if (_busy) return;
    if (widget.pass.store == null) {
      await ShopScreen.open(context);
      if (mounted && widget.pass.permanent) Navigator.pop(context, false);
      return;
    }
    GameFeedback.button(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (await widget.pass.purchase()) {
        if (mounted) Navigator.pop(context, true);
        return;
      }
      if (mounted) {
        _error = context.tr(
          'Satın alma tamamlanmadı.',
          'Purchase not completed.',
        );
      }
    } catch (_) {
      if (mounted) {
        _error = context.tr(
          'Satın alma doğrulanamadı.',
          'Could not verify purchase.',
        );
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  String _code = '';
  Future<void> _test() async {
    if (kReleaseMode || _busy) return;
    if (_code != '123456') {
      setState(() => _error = context.tr('Kod hatalı.', 'Incorrect code.'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final shop = StudioScope.read(context);
    try {
      await shop.testBuy(Studio.bundle);
      shop.purchased = null;
      if (!mounted) return;
      if (shop.testPremium) {
        Navigator.pop(context, true);
        return;
      }
    } catch (_) {
      // Leave the form open for a retry.
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = context.tr('Test açılamadı.', 'Test unavailable.');
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: _PremiumScaffold(
      title: 'Premium',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            height: 82,
            child: StudioCollectible(item: Studio.signatureBadge),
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
          ListTile(
            key: const ValueKey('premium_purchase'),
            enabled: !_busy,
            onTap: _busy ? null : _buy,
            leading: const Icon(Icons.diamond_rounded),
            title: Text(
              widget.pass.store == null
                  ? 'Premium Shop'
                  : context.tr(
                      'Google Play ile satın al',
                      'Buy on Google Play',
                    ),
            ),
            subtitle: Text(
              widget.pass.store != null
                  ? context.tr('Kalıcı Premium', 'Permanent Premium')
                  : context.tr(
                      'Kalıcı Premium paketini incele',
                      'Explore the permanent Premium bundle',
                    ),
            ),
          ),
          if (!kReleaseMode && widget.pass.store == null) ...[
            const Divider(),
            TextField(
              key: const ValueKey('premium_code'),
              enabled: !_busy,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              obscureText: true,
              onChanged: (text) => _code = text,
              onSubmitted: (_) => _test(),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.science_outlined),
                labelText: context.tr(
                  'Geliştirici test kodu',
                  'Developer test code',
                ),
              ),
            ),
            OutlinedButton(
              key: const ValueKey('premium_submit'),
              onPressed: _busy ? null : _test,
              child: Text(
                context.tr('Test Premium’u aç', 'Enable test Premium'),
              ),
            ),
          ],
          if (_error != null)
            Text(_error!, style: const TextStyle(color: _gold)),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: Text(context.tr('Kapat', 'Close')),
          ),
        ],
      ),
    ),
  );
}
