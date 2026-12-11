import 'package:flutter/material.dart';

import '../settings/game_settings.dart';

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = GameSettingsScope.of(context).accent.color;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Hakkında ve Yasal',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: <Widget>[
          _LegalCard(
            icon: Icons.shield_outlined,
            accent: accent,
            title: 'Gizlilik Politikası',
            body:
                'Nanogram 3D tamamen çevrimdışı ve yerel olarak çalışan bir '
                'bulmaca oyunudur. Uygulama; kişisel veri, konum, cihaz '
                'kimliği, kullanım analitiği veya reklam verisi toplamaz, '
                'işlemez ve üçüncü taraflarla paylaşmaz.\n\n'
                'Tamamladığınız kupalar ve ses, titreşim, hareket, vurgu rengi '
                'tercihleriniz cihazınızda saklanır. Paylaş düğmesi seçtiğiniz '
                'uygulamaya oyun bağlantısını ve kupa sayınızı iletir.',
          ),
          const SizedBox(height: 14),
          _LegalCard(
            icon: Icons.description_outlined,
            accent: accent,
            title: 'Kullanım Sözleşmesi',
            body:
                'Nanogram 3D, kişisel ve ticari olmayan eğlence amaçlı '
                'sunulmaktadır. Oyun içi 3B kupa modelleri, bulmaca '
                'tasarımları ve arayüz öğeleri uygulama kapsamında sağlanır.\n\n'
                'Uygulama "olduğu gibi" sunulmaktadır; yerel ilerleme ve '
                'tercih verileri cihazınızdaki uygulama verileri temizlendiğinde '
                'sıfırlanabilir.',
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
