import 'shop_screen.dart';

import 'package:flutter/material.dart';

import '../services/premium_pass.dart';
import '../services/sample_ads.dart';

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
    required Future<RewardResult> Function()? watchAd,
  }) async {
    if (!pass.active) {
      final granted = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(builder: (_) => _UnlockPage(pass, watchAd)),
      );
      if (granted != true) return pass.active;
      if (!context.mounted) return true;
      await showSuccess(context, purchase: pass.permanent);
    } else {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => _ActivePremiumPage(pass)),
      );
      return pass.active;
    }
    return pass.active;
  }

  static Future<void> showSuccess(
    BuildContext context, {
    bool purchase = false,
    bool renewal = false,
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
                SizedBox(height: 144, child: GoldenHeart(autoRotate: !reduced)),
                Text(
                  purchase
                      ? ctx.tr('Satın alma başarılı!', 'Purchase successful!')
                      : renewal
                      ? ctx.tr('Premium yenilendi!', 'Premium renewed!')
                      : ctx.tr('Ödülünü kazandın!', 'You earned a reward!'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  purchase
                      ? ctx.tr(
                          'Kalıcı Premium açıldı. 12 tasarım artık senin. İki oyunda da reklamlar ve destek istekleri kapalı.',
                          'Permanent Premium includes all 12 designs, no ads and no support prompts.',
                        )
                      : ctx.tr(
                          'İki oyunda da reklamlar ve destek istekleri 30 dakika kapalı.',
                          'Enjoy 30 minutes without ads or support prompts in both games.',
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
            'Her iki oyunda da reklam gösterilmez.',
            'No ads are shown in either game.',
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
            '6 sahne, 3 masa ve 3 saat. Tasarımlar yalnızca satın alınan pakete dahildir.',
            '6 scenes, 3 benches and 3 clocks. Designs are included only in the purchased bundle.',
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
  const _ActivePremiumPage(this.pass);
  final PremiumPass pass;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: pass,
    builder: (context, _) => pass.active
        ? _PremiumScaffold(
            title: 'Premium',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  height: 112,
                  child: GoldenHeart(autoRotate: false),
                ),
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
                  pass.permanent
                      ? context.tr(
                          'Kalıcı Premium ile iki oyun da reklamsız.',
                          'Permanent Premium removes ads in both games.',
                        )
                      : context.tr(
                          'Premium süren bitene kadar iki oyun da reklamsız.',
                          'Both games are ad-free until your pass expires.',
                        ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 20),
                if (!pass.permanent)
                  StreamBuilder<int>(
                    stream: Stream.periodic(
                      const Duration(seconds: 1),
                      (i) => i,
                    ),
                    builder: (context, _) {
                      final seconds = (pass.remaining.inMilliseconds / 1000)
                          .ceil()
                          .clamp(0, 1800);
                      final time =
                          '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
                      return Text(
                        context.tr('Kalan süre  $time', 'Time left  $time'),
                        style: const TextStyle(
                          color: _gold,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 12),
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
          )
        : _PremiumScaffold(
            title: 'Premium',
            child: Text(
              context.tr(
                'Premium süren doldu.',
                'Your Premium pass has expired.',
              ),
            ),
          ),
  );
}

class _UnlockPage extends StatefulWidget {
  const _UnlockPage(this.pass, this.watchAd);
  final PremiumPass pass;
  final Future<RewardResult> Function()? watchAd;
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

  Future<void> _watch() async {
    if (_busy) return;
    GameFeedback.button(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.watchAd?.call() ?? RewardResult.unavailable;
      if (result == RewardResult.earned) {
        await widget.pass.grantReward();
        if (mounted) Navigator.pop(context, true);
        return;
      }
      if (!mounted) return;
      _error = result == RewardResult.skipped
          ? context.tr(
              'Reklam tamamlanmadı. Premium açılmadı.',
              'Ad not completed. Premium was not activated.',
            )
          : context.tr(
              'Reklam yüklenemedi. Daha sonra tekrar dene.',
              'Ad unavailable. Please try again later.',
            );
    } catch (_) {
      if (mounted) {
        _error = context.tr('Ödül kaydedilemedi.', 'Could not save reward.');
      }
    }
    if (mounted) setState(() => _busy = false);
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
          NeonMenuButton(
            key: const ValueKey('premium_reward'),
            label: _busy
                ? context.tr('YÜKLENİYOR…', 'LOADING…')
                : context.tr(
                    'REKLAM İZLE • 30 DK PREMIUM',
                    'WATCH AD • 30 MIN PREMIUM',
                  ),
            icon: Icons.ondemand_video_rounded,
            neonColor: _gold,
            highlighted: true,
            onTap: _watch,
          ),
          const SizedBox(height: 8),
          Text(
            _error ??
                context.tr(
                  'Ödüllü reklamı tamamla. İki oyunda 30 dakika Premium kazan.',
                  'Complete the rewarded ad for 30 minutes of Premium in both games.',
                ),
            textAlign: TextAlign.center,
            style: TextStyle(color: _error == null ? Colors.white70 : _gold),
          ),
          const SizedBox(height: 18),
          const Divider(),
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
