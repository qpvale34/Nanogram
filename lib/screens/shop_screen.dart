import 'premium_access.dart';
import '../widgets/studio_details.dart';

import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../models/nonogram_puzzle.dart';
import '../services/game_feedback.dart';
import '../services/studio_shop.dart';
import '../viewer/glb_3d_viewer.dart';
import '../widgets/studio_art.dart';

extension on Studio {
  String title(BuildContext c) => switch (this) {
    Studio.classic => c.tr('Klasik', 'Classic'),
    Studio.aurora => c.tr('Kuzey Işıkları', 'Northern Lights'),
    Studio.sunset => c.tr('Gün Batımı', 'Sunset'),
    Studio.cosmos => c.tr('Satürn', 'Saturn'),
    Studio.volcano => c.tr('Lav Vadisi', 'Lava Valley'),
    Studio.reef => c.tr('Mercan Resifi', 'Coral Reef'),
    Studio.forest => c.tr('Ay Ormanı', 'Moon Forest'),
    Studio.clockStandard => c.tr('Klasik saat', 'Classic clock'),
    Studio.clockGold => c.tr('Altın saat', 'Gold clock'),
    Studio.clockIce => c.tr('Buz saati', 'Ice clock'),
    Studio.clockNeon => c.tr('Neon saat', 'Neon clock'),
    Studio.benchStandard => c.tr('Klasik masa', 'Classic bench'),
    Studio.benchJade => c.tr('Yeşim masa', 'Jade bench'),
    Studio.benchCopper => c.tr('Bakır masa', 'Copper bench'),
    Studio.benchCarbon => c.tr('Karbon masa', 'Carbon bench'),
    Studio.bundle => c.tr('Kalıcı Premium', 'Permanent Premium'),
  };
  Color get accent => switch (this) {
    Studio.classic => const Color(0xff73e2ff),
    Studio.aurora => const Color(0xff64faca),
    Studio.sunset => const Color(0xffffba82),
    Studio.cosmos => const Color(0xffceacff),
    Studio.forest || Studio.benchJade => const Color(0xff83efc1),
    Studio.volcano || Studio.benchCopper => const Color(0xffff9874),
    Studio.clockGold || Studio.bundle => const Color(0xffffd075),
    _ => const Color(0xff73e2ff),
  };
}

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});
  static Future<void> open(BuildContext context) async {
    GameFeedback.button(context);
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => const ShopScreen()));
  }

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late final StudioShop shop;
  bool restored = false;
  StudioKind section = StudioKind.scene;

  @override
  void initState() {
    super.initState();
    shop = StudioScope.read(context);
    shop.addListener(_success);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) shop.refresh(prices: true);
    });
  }

  @override
  void dispose() {
    shop.removeListener(_success);
    super.dispose();
  }

  Future<void> _success() async {
    final item = shop.purchased;
    if (item == null ||
        !shop.owns(item) ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    shop.purchased = null;
    if (item == Studio.bundle) {
      await PremiumAccess.showSuccess(context, purchase: true);
      return;
    }
    final use = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(
          Icons.check_circle_outline_rounded,
          color: item.accent,
          size: 44,
        ),
        title: Text(c.tr('Satın alma tamamlandı', 'Purchase complete')),
        content: Text(
          c.tr(
            'Teşekkürler! ${item.title(c)} temasını artık iki oyunda da kullanabilirsin.',
            'Thank you! You can now use ${item.title(c)} in both games.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(c.tr('Sonra', 'Later')),
          ),
          FilledButton(
            key: const ValueKey('shop_apply_purchase'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(c.tr('Şimdi kullan', 'Use now')),
          ),
        ],
      ),
    );
    if (use == true && mounted) await shop.select(item);
  }

  String? message(BuildContext c) => switch (shop.status) {
    'loading' || 'idle' => null,
    'not_configured' => c.tr(
      'Temaları inceleyebilirsin. Bu sürümde Google Play satışları henüz açık değil.',
      'Preview the themes here. Google Play purchases are not enabled in this build.',
    ),
    'pending' => c.tr(
      'Ödeme bekleniyor. Google Play onayladığında tema açılacak.',
      'Payment pending. The theme unlocks after Google Play approval.',
    ),
    'checkout' => c.tr(
      'Google Play onayı bekleniyor.',
      'Waiting for Google Play.',
    ),
    'cancelled' => c.tr('Satın alma iptal edildi.', 'Purchase cancelled.'),
    'ready' =>
      restored
          ? c.tr('Satın almalar kontrol edildi.', 'Purchases checked.')
          : null,
    'unavailable' => c.tr(
      'Ürün veya fiyat değişti. Yenile ve tekrar dene.',
      'Product or price changed. Refresh and try again.',
    ),
    _ => c.tr(
      'Google Play doğrulaması yapılamadı. Bağlantını kontrol edip tekrar dene.',
      'Could not verify purchases. Check your connection and try again.',
    ),
  };

  Future<void> _buy(Studio item, String price) async {
    final bundle = item == Studio.bundle;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(Icons.diamond_rounded, color: item.accent, size: 36),
        title: Text(item.title(c)),
        content: SingleChildScrollView(
          child: Text(
            bundle
                ? c.tr(
                    'Kalıcı reklamsız oyun ve 12 tasarım. ${shop.remaining} yeni tasarım açılacak. Önceki satın alımlar paket fiyatını düşürmez.\n\nTek ödeme · $price',
                    'Permanent ad-free play and 12 designs. ${shop.remaining} new designs will unlock. Earlier purchases do not reduce the price.\n\nOne-time payment · $price',
                  )
                : c.tr(
                    'Bu tasarımı iki oyunda da kullanabilirsin. Premium ayrıca satılır.\n\nTek ödeme · $price',
                    'Use this design in both games. Premium sold separately.\n\nOne-time payment · $price',
                  ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(c.tr('İptal', 'Cancel')),
          ),
          FilledButton(
            key: const ValueKey('confirm_buy'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(c.tr('Google Play’e geç', 'Continue to Google Play')),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await shop.buy(item, price);
  }

  Widget _bundle(BuildContext c) {
    final price = shop.price(Studio.bundle);
    final owned = shop.hasBundle;
    final label = owned
        ? c.tr('Aktif', 'Active')
        : shop.pending(Studio.bundle)
        ? c.tr('Bekliyor', 'Pending')
        : price ?? c.tr('Yakında', 'Coming soon');
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xff433326), Color(0xff271f29)],
        ),
        border: Border.all(color: const Color(0xffb68a50)),
        borderRadius: BorderRadius.circular(17),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.diamond_rounded, color: Color(0xffffdb8a)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  Studio.bundle.title(c),
                  style: const TextStyle(
                    color: Color(0xffffde96),
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            c.tr(
              'Reklamsız oyun • 6 sahne, 3 masa, 3 saat',
              'Ad-free play • 6 scenes, 3 benches, 3 clocks',
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey('shop_bundle'),
              onPressed:
                  owned ||
                      shop.busy ||
                      shop.blocked(Studio.bundle) ||
                      price == null
                  ? null
                  : () => _buy(Studio.bundle, price),
              style: FilledButton.styleFrom(
                backgroundColor: Studio.bundle.accent,
                foregroundColor: Colors.black,
                disabledForegroundColor: Studio.bundle.accent,
              ),
              child: Text(
                owned
                    ? label
                    : c.tr('Tüm paketi al · $label', 'Get everything · $label'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff05121f),
    appBar: AppBar(
      title: const Text('Premium Shop'),
      actions: [
        IconButton(
          key: const ValueKey('restore_studios'),
          tooltip: context.tr('Satın almaları geri yükle', 'Restore purchases'),
          icon: const Icon(Icons.restore_rounded),
          onPressed: () {
            if (shop.busy) return;
            GameFeedback.button(context);
            restored = true;
            shop.refresh(prices: true);
          },
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListenableBuilder(
            listenable: shop,
            builder: (context, _) {
              final info = message(context);
              final items = [
                for (final free in [false, true])
                  for (final item in Studio.values)
                    if (item.kind == section && item.free == free) item,
              ];
              return ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
                children: [
                  _bundle(context),
                  if (shop.busy) const LinearProgressIndicator(minHeight: 2),
                  if (info != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          info,
                          style: const TextStyle(color: Color(0xffffd69d)),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    context.tr('Tek tek seç', 'Pick individually'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final (kind, title) in [
                        (StudioKind.scene, context.tr('Sahne', 'Scene')),
                        (StudioKind.bench, context.tr('Masa', 'Bench')),
                        (StudioKind.clock, context.tr('Saat', 'Clock')),
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: TextButton(
                              key: ValueKey('category_${kind.name}'),
                              style: TextButton.styleFrom(
                                backgroundColor: section == kind
                                    ? const Color(0xff75e4fa)
                                    : const Color(0xff153047),
                                foregroundColor: section == kind
                                    ? Colors.black
                                    : Colors.white,
                              ),
                              onPressed: () {
                                GameFeedback.button(context);
                                setState(() => section = kind);
                              },
                              child: Text(title),
                            ),
                          ),
                        ),
                    ],
                  ),
                  for (final item in items) _card(context, item),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _card(BuildContext c, Studio item) {
    final active = shop.isSelected(item);
    final owned = shop.owns(item);
    final price = shop.price(item);
    final pending = shop.pending(item);
    final available =
        !active &&
        !shop.busy &&
        (owned || (!shop.blocked(item) && price != null));
    final label = active
        ? c.tr('Seçili', 'Active')
        : owned
        ? c.tr('Kullan', 'Apply')
        : pending
        ? c.tr('Bekliyor', 'Pending')
        : price == null
        ? c.tr('Önizleme', 'Preview')
        : c.tr('Satın al · $price', 'Buy · $price');
    return Container(
      margin: const EdgeInsets.only(top: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xff0c2031),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: item.accent.withValues(alpha: active ? 1 : .32),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 136,
            child: RepaintBoundary(
              child: ColoredBox(
                color: const Color(0xff1a2031),
                child: item.kind != StudioKind.scene
                    ? Center(child: StudioDetailPreview(item: item))
                    : CustomPaint(
                        painter: StudioArt(item),
                        child: Center(
                          child: SizedBox.square(
                            dimension: 120,
                            child: TrophyThumbnail(
                              assetPath: kBuiltInPuzzles.first.glbAssetPath,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  item.title(c),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                FilledButton.icon(
                  key: ValueKey('shop_${item.name}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: item.accent,
                    foregroundColor: const Color(0xff05121f),
                    disabledForegroundColor: active
                        ? item.accent
                        : Colors.white70,
                  ),
                  icon: Icon(
                    active
                        ? Icons.check_rounded
                        : owned
                        ? Icons.palette_outlined
                        : Icons.shopping_bag_outlined,
                    size: 18,
                  ),
                  label: Text(label),
                  onPressed: available
                      ? () {
                          GameFeedback.button(c);
                          restored = false;
                          if (owned) {
                            shop.select(item);
                          } else if (price != null) {
                            _buy(item, price);
                          }
                        }
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
