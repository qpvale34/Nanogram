import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../services/sample_ads.dart';
import 'campaign.dart';
import 'cat.dart';
import 'parlor.dart';
import 'premium_access.dart';
import 'quests.dart';
import 'shop_billing.dart';

enum _Choice { premium, rewarded }

/// Returns true only for an explicit request to visit the full bundle.
Future<bool> offerSupport(
  BuildContext context,
  Campaign save, {
  required int completedLevel,
  Future<RewardResult> Function()? watchAd,
}) async {
  if (PremiumAccess(save).active) return false;
  final journal = CatJournal(save);
  final choice = await showDialog<_Choice>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SupportDialog(journal, completedLevel, watchAd),
  );
  if (choice == _Choice.rewarded && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.tr(
            'Teşekkürler! Kedi Evi’ne 1 bonus yumak eklendi.',
            'Thank you! 1 bonus yarn added to your Cat House.',
          ),
        ),
      ),
    );
  }
  return choice == _Choice.premium;
}

class _SupportDialog extends StatefulWidget {
  const _SupportDialog(this.journal, this.completedLevel, this.watchAd);
  final CatJournal journal;
  final int completedLevel;
  final Future<RewardResult> Function()? watchAd;

  @override
  State<_SupportDialog> createState() => _SupportDialogState();
}

class _SupportDialogState extends State<_SupportDialog> {
  bool busy = false;
  RewardResult? error;
  bool get premium => PremiumAccess(widget.journal.save).active;
  bool get current => mounted && ModalRoute.isCurrentOf(context) == true;

  @override
  void initState() {
    super.initState();
    ShopBilling.instance.addListener(_checkAccess);
  }

  void _checkAccess() {
    if (premium && current) Navigator.pop(context);
  }

  @override
  void dispose() {
    ShopBilling.instance.removeListener(_checkAccess);
    super.dispose();
  }

  Future<void> _watch() async {
    if (busy || !current || premium) return;
    setState(() {
      busy = true;
      error = null;
    });
    Future<bool>? credit;
    final journal = widget.journal;
    void grant() {
      credit ??= journal.grantSupportBonus().catchError((Object _) => false);
    }

    try {
      final result =
          await (widget.watchAd?.call() ??
              SampleAds.watch(
                canShow: () =>
                    current &&
                    !premium &&
                    WidgetsBinding.instance.lifecycleState ==
                        AppLifecycleState.resumed,
                onEarned: grant,
              ));
      if (!current) return;
      if (result == RewardResult.earned || credit != null) {
        grant();
        final saved = await credit!;
        if (!mounted || !current) return;
        if (saved) {
          Navigator.pop(context, _Choice.rewarded);
          return;
        }
      }
      error = result;
    } catch (_) {
      error = RewardResult.unavailable;
    }
    if (current) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    Widget option(
      String key,
      IconData icon,
      String label,
      Color bg,
      Color fg,
      VoidCallback action,
    ) => Expanded(
      child: FilledButton(
        key: ValueKey(key),
        onPressed: busy ? null : action,
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 15),
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: .55),
          disabledForegroundColor: cocoa,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 30),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ],
        ),
      ),
    );

    return Dialog(
      key: const ValueKey('nano_support'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      backgroundColor: cream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Tabby(size: 86, index: 1, happy: true),
              const SizedBox(height: 6),
              Text(
                tr(
                  'Bölüm ${widget.completedLevel} tamamlandı!',
                  'Level ${widget.completedLevel} complete!',
                ),
                style: const TextStyle(
                  color: berry,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr('Destek ol', 'Support us'),
                style: const TextStyle(
                  color: cocoa,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tr(
                  'Reklamı tamamla, 1 bonus yumak kazan. Premium ile reklamsız oyna.',
                  'Finish the ad for 1 bonus yarn. Get Premium to play ad-free.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(color: cocoa, fontSize: 15),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  option(
                    'nano_support_ad',
                    Icons.ondemand_video_rounded,
                    tr('Reklam izle', 'Watch ad'),
                    berry,
                    Colors.white,
                    _watch,
                  ),
                  const SizedBox(width: 10),
                  option(
                    'nano_support_premium',
                    Icons.diamond_rounded,
                    tr('Premium ol', 'Get Premium'),
                    const Color(0xffffdf93),
                    const Color(0xff79450b),
                    () => Navigator.pop(context, _Choice.premium),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (busy || error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    busy
                        ? tr('Test reklamı yükleniyor…', 'Loading test ad…')
                        : error == RewardResult.skipped
                        ? tr(
                            'Reklam tamamlanmadı. Tekrar deneyebilirsin.',
                            'Ad skipped. You can try again.',
                          )
                        : tr(
                            'Reklam kullanılamıyor. Tekrar deneyebilir veya devam edebilirsin.',
                            'Ad unavailable. Try again or continue.',
                          ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: berry,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              TextButton(
                key: const ValueKey('nano_support_skip'),
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(foregroundColor: cocoa),
                child: Text(
                  tr(
                    'Hayır, destek olmadan devam et',
                    'No, continue without supporting',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
