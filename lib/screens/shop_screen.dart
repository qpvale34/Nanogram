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
  };
  Color get accent => switch (this) {
    Studio.classic => const Color(0xff73e2ff),
    Studio.aurora => const Color(0xff64faca),
    Studio.sunset => const Color(0xffffba82),
    Studio.cosmos => const Color(0xffceacff),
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

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff05121f),
    appBar: AppBar(title: Text(context.tr('Mağaza', 'Shop'))),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListenableBuilder(
            listenable: shop,
            builder: (context, _) {
              final info = message(context);
              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
                children: [
                  Text(
                    context.tr('Sahne temaları', 'Stage themes'),
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr(
                      'Bir kez satın al, iki oyunda da kullan. Temalar Premium’dan bağımsızdır ve puanı etkilemez.',
                      'Buy once, use in both games. Themes are separate from Premium and do not affect scores.',
                    ),
                    style: const TextStyle(
                      color: Color(0xffb9cedb),
                      height: 1.4,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const ValueKey('restore_studios'),
                      onPressed: shop.busy
                          ? null
                          : () {
                              GameFeedback.button(context);
                              restored = true;
                              shop.refresh(prices: true);
                            },
                      icon: const Icon(Icons.restore_rounded, size: 20),
                      label: Text(
                        context.tr(
                          'Satın almaları geri yükle',
                          'Restore purchases',
                        ),
                      ),
                    ),
                  ),
                  if (shop.busy) const LinearProgressIndicator(minHeight: 2),
                  if (info != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        info,
                        style: const TextStyle(color: Color(0xffffd69d)),
                      ),
                    ),
                  for (final item in const [
                    Studio.aurora,
                    Studio.sunset,
                    Studio.cosmos,
                    Studio.classic,
                  ])
                    _card(context, item),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _card(BuildContext c, Studio item) {
    final active = shop.selected == item;
    final owned = shop.owns(item);
    final price = shop.price(item);
    final pending = shop.pending(item);
    final available =
        !active && !shop.busy && !pending && (owned || price != null);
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
                child: CustomPaint(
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
                            shop.buy(item, price);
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
