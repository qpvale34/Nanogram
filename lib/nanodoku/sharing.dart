import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/language.dart';
import 'campaign.dart';
import 'league.dart';

const _apkChannel = MethodChannel('com.nanodoku.app/share');
const _builds =
    'https://github.com/qpvale34/Nanogram/actions/workflows/build-android-apk.yml?query=branch%3Ananodoku+is%3Asuccess';

void shareError(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        context.tr(
          'Paylaşım açılamadı. Tekrar dene.',
          'Could not open sharing. Please retry.',
        ),
      ),
    ),
  );
}

Future<void> shareGame(BuildContext context) async {
  final apk = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const ValueKey('nano_send_apk'),
            leading: const Icon(Icons.android_rounded),
            title: Text(
              context.tr('Nanodoku APK’sını gönder', 'Send Nanodoku APK'),
            ),
            subtitle: Text(
              context.tr(
                'Android · Oyun kayıtlarını içermez',
                'Android · Excludes saved games',
              ),
            ),
            onTap: () => Navigator.pop(sheet, true),
          ),
          ListTile(
            key: const ValueKey('nano_send_link'),
            leading: const Icon(Icons.link_rounded),
            title: Text(
              context.tr('İndirme bağlantısını paylaş', 'Share download link'),
            ),
            subtitle: Text(
              context.tr(
                'GitHub Actions · Oturum açmak gerekir',
                'GitHub Actions · Sign-in required',
              ),
            ),
            onTap: () => Navigator.pop(sheet, false),
          ),
        ],
      ),
    ),
  );
  if (apk == null || !context.mounted) return;
  final invite = context.tr(
    'Nanodoku’da 6 adayı keşfet, gizli kedileri bul!',
    'Explore 6 islands and find the hidden cats in Nanodoku!',
  );
  try {
    if (apk) {
      final path = await _apkChannel.invokeMethod<String>('installedApk');
      if (!context.mounted) return;
      if (path == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr(
                'Bu kurulum parçalı. İndirme bağlantısını paylaşabilirsin.',
                'This installation uses split APKs. Share the download link instead.',
              ),
            ),
          ),
        );
        return;
      }
      await SharePlus.instance.share(
        ShareParams(
          subject: 'Nanodoku',
          files: [
            XFile(path, mimeType: 'application/vnd.android.package-archive'),
          ],
        ),
      );
    } else {
      await SharePlus.instance.share(
        ShareParams(
          subject: 'Nanodoku',
          text:
              '$invite\n$_builds\n${context.tr("Son başarılı derlemeyi aç ve nanodoku-android-arm64 dosyasını indir.", "Open the latest successful build and download nanodoku-android-arm64.")}',
        ),
      );
    }
  } catch (_) {
    if (context.mounted) shareError(context);
  }
}

Future<bool> confirmClearScore(BuildContext context, League league) async {
  final name = playerName(context, league.save.player);
  final points = league.points;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(context.tr('Puan silinsin mi?', 'Delete score?')),
      content: Text(
        context.tr(
          '$name için $points puan silinecek. Bölümler, yıldızlar, kediler ve kupa korunacak. Tekrar oynayarak puan kazanabilirsin. Bu işlem geri alınamaz.',
          'Delete $points points for $name? Levels, stars, cats and trophy stay unlocked. Replay levels to earn points again. This cannot be undone.',
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('nano_cancel_clear'),
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(context.tr('Vazgeç', 'Cancel')),
        ),
        FilledButton(
          key: const ValueKey('nano_confirm_clear'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xffa42542),
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(context.tr('Puanı sil', 'Delete score')),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;
  league.clearScore();
  return true;
}
