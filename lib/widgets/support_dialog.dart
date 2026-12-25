import 'package:flutter/material.dart';

import '../l10n/language.dart';

enum SupportChoice { premium, video, skip }

Future<SupportChoice> showSupportDialog(BuildContext context) async {
  final result = await showDialog<SupportChoice>(
    context: context,
    builder: (context) => const _SupportDialog(),
  );
  return result ?? SupportChoice.skip;
}

class _SupportDialog extends StatelessWidget {
  const _SupportDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const ValueKey('support_dialog'),
      backgroundColor: const Color(0xff0b131e),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xff22d3ee), width: 1.2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xff164e63).withValues(alpha: 0.45),
                  border: Border.all(color: const Color(0xff22d3ee)),
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: Color(0xffef4444),
                  size: 26,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr('Destek ol', 'Support us'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xfff0f9ff),
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr(
                  'İsteğe bağlı bir Google test reklamı izleyerek 30 dakika Premium kazanabilirsin.',
                  'Watch an optional Google test ad to earn 30 minutes of Premium.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xffbae6fd),
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const ValueKey('support_premium'),
                      onPressed: () =>
                          Navigator.of(context).pop(SupportChoice.premium),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xfff59e0b),
                        foregroundColor: const Color(0xff0b131e),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.diamond_rounded, size: 18),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          context.tr('Premium ol', 'Go Premium'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const ValueKey('support_watch'),
                      onPressed: () =>
                          Navigator.of(context).pop(SupportChoice.video),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff22d3ee),
                        foregroundColor: const Color(0xff0b131e),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.ondemand_video_rounded, size: 18),
                      label: SizedBox(
                        child: Text(
                          context.tr(
                            'Reklam izle, destek ol',
                            'Watch ad, support',
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextButton(
                key: const ValueKey('support_skip'),
                onPressed: () => Navigator.of(context).pop(SupportChoice.skip),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xff94a3b8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                child: Text(
                  context.tr(
                    'Hayır, destek olmadan devam et',
                    'No, continue without supporting',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
