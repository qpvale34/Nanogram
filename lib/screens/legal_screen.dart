import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../settings/game_settings.dart';

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = GameSettingsScope.of(context).accent.color;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('Hakkında ve Yasal', 'About & Legal'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: <Widget>[
          _LegalCard(
            icon: Icons.shield_outlined,
            accent: accent,
            title: context.tr('Gizlilik Politikası', 'Privacy Policy'),
            body: context.tr(
              'Nanogram 3D ve Hekzagram 3D çevrimdışı oynanır. Oyuncu adınız, '
                  'ilerlemeniz, puanlarınız, kupalarınız ve tercihleriniz cihazda '
                  'saklanır. Aynı cihazdaki diğer oyuncular skor tablosunda adınızı '
                  've puanlarınızı görebilir.\n\n'
                  'Uygulama bu kayıtları bir sunucuya göndermez. Paylaş düğmesi seçtiğiniz '
                  'uygulamaya oyun bağlantısını ve kupa sayınızı iletir.\n\n'
                  'Skor kartı oyuncu adını, puanı, oyun modunu ve modeli içerir. Paylaşacağın uygulamayı sen seçersin. Silinen skorlar cihazdaki çöp kutusunda 30 gün tutulur. İstersen daha önce kalıcı olarak silebilirsin.\n\n'
                  'Android test reklamları internet kullanır. Google Mobile Ads, reklam sunumu ve '
                  'sahtekârlığı önlemek için IP adresi, cihaz tanımlayıcıları, etkileşim ve '
                  'tanılama verilerini işleyebilir. Ödüllü reklam isteğe bağlıdır. '
                  'Premium bitiş zamanı cihazda saklanır.\n\nTasarımlar tek tek veya kalıcı Premium paketiyle tek seferlik satın alınabilir. Önceki alımlar paket fiyatını değiştirmez. Ödemeyi Google Play işler. Uygulama satın almayı doğrulamak için Play hesabındaki ürünleri sorgular. Kart bilgilerini almaz.',
              'Nanogram 3D and Hekzagram 3D are played offline. Your player name, '
                  'progress, scores, trophies, and preferences are stored on your device. '
                  'Other players on the same device can see your name and scores on the '
                  'leaderboard.\n\n'
                  'The app does not send these records to a server. The Share button '
                  'sends the game link and your trophy count to the app you choose.\n\n'
                  'Score cards show the player name, score, mode and model. You choose which app receives them. Deleted scores stay in local Trash for 30 days unless you permanently delete them sooner.\n\n'
                  'Android test ads use the internet. Google Mobile Ads may process IP addresses, '
                  'device identifiers, interactions and diagnostics to serve ads and prevent fraud. '
                  'Rewarded ads are optional. Your Premium expiry time is stored on this device.\n\nDesigns are sold individually or with permanent Premium. Earlier purchases do not reduce the bundle price. Google Play handles payment. The app checks Play purchases to verify ownership and does not receive card details.',
            ),
          ),
          const SizedBox(height: 14),
          _LegalCard(
            icon: Icons.description_outlined,
            accent: accent,
            title: context.tr('Kullanım Sözleşmesi', 'Terms of Use'),
            body: context.tr(
              'Nanogram 3D, kişisel ve ticari olmayan eğlence amaçlı '
                  'sunulmaktadır. Oyun içi 3B kupa modelleri, bulmaca '
                  'tasarımları ve arayüz öğeleri uygulama kapsamında sağlanır.\n\n'
                  'Uygulama "olduğu gibi" sunulmaktadır; yerel ilerleme ve '
                  'tercih verileri cihazınızdaki uygulama verileri temizlendiğinde '
                  'sıfırlanabilir.',
              'Nanogram 3D is provided for personal, non-commercial entertainment. '
                  'In-game 3D trophy models, puzzle designs, and UI elements are '
                  'provided as part of the app.\n\n'
                  'The app is provided "as is"; local progress and preference data may '
                  'be reset when app data is cleared on your device.',
            ),
          ),
        ],
      ),
    );
  }
}

class _LegalCard extends StatelessWidget {
  const _LegalCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141720),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            body,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
