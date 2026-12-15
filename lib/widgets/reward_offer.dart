import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../services/sample_ads.dart';

Future<bool> showRewardOffer(
  BuildContext context, {
  required Future<RewardResult> Function()? watchAd,
  required Future<void> Function() grant,
  int? stage,
  String? game,
}) async {
  final renewal = stage == null;
  bool busy = false;
  String? error;
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, update) {
            Future<void> watch() async {
              if (busy) return;
              update(() {
                busy = true;
                error = null;
              });
              try {
                final result =
                    await watchAd?.call() ?? RewardResult.unavailable;
                if (result == RewardResult.earned) {
                  await grant();
                  if (context.mounted) Navigator.pop(context, true);
                  return;
                }
                if (!context.mounted) return;
                error = result == RewardResult.skipped
                    ? context.tr(
                        'Video tamamlanmadı. Ödül kazanılmadı.',
                        'Video incomplete. No reward earned.',
                      )
                    : context.tr(
                        'Video yüklenemedi. Tekrar deneyebilirsin.',
                        'Video unavailable. You can try again.',
                      );
              } catch (_) {
                if (!context.mounted) return;
                error = context.tr(
                  'Ödül kaydedilemedi. Tekrar dene.',
                  'Could not save the reward. Try again.',
                );
              }
              update(() => busy = false);
            }

            return PopScope(
              canPop: !busy,
              child: AlertDialog(
                key: ValueKey(renewal ? 'renewal_offer' : 'stage_offer'),
                scrollable: true,
                backgroundColor: const Color(0xff0b1c30),
                icon: Icon(
                  renewal
                      ? Icons.workspace_premium_rounded
                      : Icons.lock_open_rounded,
                  color: const Color(0xffffd371),
                  size: 36,
                ),
                title: Text(
                  renewal
                      ? context.tr('Premium süren doldu', 'Premium expired')
                      : '$game · Stage $stage',
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      renewal
                          ? context.tr(
                              'Ödüllü video izleyerek Premium süreni 30 dakika daha uzatmak ister misin?',
                              'Watch a rewarded video for 30 more minutes of Premium?',
                            )
                          : context.tr(
                              'Bu aşama için Premium gerekiyor. Ödüllü video izleyerek iki oyunda da 30 dakika reklamsız Premium kullanmak ister misin?',
                              'This stage requires Premium. Watch a rewarded video for 30 minutes of ad-free Premium in both games?',
                            ),
                    ),
                    if (busy)
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: LinearProgressIndicator(),
                      ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          error!,
                          style: const TextStyle(color: Color(0xffffb899)),
                        ),
                      ),
                  ],
                ),
                actions: [
                  TextButton(
                    key: const ValueKey('reward_no'),
                    onPressed: busy
                        ? null
                        : () => Navigator.pop(context, false),
                    child: Text(context.tr('Hayır', 'No')),
                  ),
                  FilledButton.icon(
                    key: const ValueKey('reward_yes'),
                    onPressed: busy ? null : watch,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      context.tr('Evet, video izle', 'Yes, watch video'),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ) ??
      false;
}
