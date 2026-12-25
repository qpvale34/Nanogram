import '../free/free_mesh.dart';
import '../free/blueprints.dart';
import '../edition.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../models/nonogram_puzzle.dart';
import '../services/game_feedback.dart';
import '../services/studio_shop.dart';
import '../viewer/glb_3d_viewer.dart';
import '../widgets/studio_art.dart';
import '../widgets/studio_collectible.dart';
import '../widgets/studio_details.dart';
import 'premium_access.dart';

extension on Studio {
  String title(BuildContext c) => switch (this) {
    Studio.classic => c.tr('Klasik', 'Classic'),
    Studio.aurora => c.tr('Kuzey Işıkları', 'Northern Lights'),
    Studio.sunset => c.tr('Gün Batımı', 'Sunset'),
    Studio.cosmos => c.tr('Satürn', 'Saturn'),
    Studio.volcano => c.tr('Lav Vadisi', 'Lava Valley'),
    Studio.reef => c.tr('Mercan Resifi', 'Coral Reef'),
    Studio.forest => c.tr('Ay Ormanı', 'Moon Forest'),
    Studio.clockStandard => c.tr('Klasik Saat', 'Classic Clock'),
    Studio.clockGold => c.tr('Altın Saat', 'Gold Clock'),
    Studio.clockIce => c.tr('Buz Saat', 'Ice Clock'),
    Studio.clockNeon => c.tr('Neon Saat', 'Neon Clock'),
    Studio.benchStandard => c.tr('Klasik Masa', 'Classic Bench'),
    Studio.benchJade => c.tr('Yeşim Masa', 'Jade Bench'),
    Studio.benchCopper => c.tr('Bakır Masa', 'Copper Bench'),
    Studio.benchCarbon => c.tr('Karbon Masa', 'Carbon Bench'),
    Studio.signatureBadge =>
      isHexApp
          ? c.tr('Turkuaz Hisar', 'Turquoise Keep')
          : c.tr('Kanatlı Yakut', 'Winged Ruby'),
    Studio.signatureBuddy =>
      isHexApp
          ? c.tr('Pirinç Şahin', 'Brass Falcon')
          : c.tr('Buz Tilkisi', 'Ice Fox'),
    Studio.signatureRelic =>
      isHexApp
          ? c.tr('Yüzen Pagoda', 'Floating Pagoda')
          : c.tr('Zümrüt Pusula', 'Emerald Compass'),
    Studio.signatureTreasure =>
      isHexApp
          ? c.tr('Yıldız Gözlemevi', 'Star Observatory')
          : c.tr('Ay Kelebeği', 'Moon Butterfly'),
    Studio.badgeNone => c.tr('Rozet Yok', 'No Badge'),
    Studio.badgeCrown => c.tr('Taç Rozeti', 'Crown Badge'),
    Studio.badgePhoenix => c.tr('Anka Rozeti', 'Phoenix Badge'),
    Studio.badgeKnight => c.tr('Şövalye Rozeti', 'Knight Badge'),
    Studio.badgePanda => c.tr('Panda Rozeti', 'Panda Badge'),
    Studio.buddyNone => c.tr('Yoldaş Yok', 'No Buddy'),
    Studio.buddyRobot => c.tr('Robot Yoldaş', 'Robot Buddy'),
    Studio.buddyCat => c.tr('Kedi Yoldaş', 'Cat Buddy'),
    Studio.buddyOwl => c.tr('Baykuş Yoldaş', 'Owl Buddy'),
    Studio.buddyDragon => c.tr('Ejderha Yoldaş', 'Dragon Buddy'),
    Studio.relicNone => c.tr('Yadigar Yok', 'No Relic'),
    Studio.relicLantern => c.tr('Fener Yadigarı', 'Lantern Relic'),
    Studio.relicShip => c.tr('Gemi Yadigarı', 'Ship Relic'),
    Studio.relicCrystal => c.tr('Kristal Yadigarı', 'Crystal Relic'),
    Studio.relicPlanet => c.tr('Gezegen Yadigarı', 'Planet Relic'),
    Studio.bundle => c.tr('Kalıcı Premium', 'Permanent Premium'),
  };

  Color get accent => switch (this) {
    Studio.classic => const Color(0xff73e2ff),
    Studio.aurora => const Color(0xff64faca),
    Studio.sunset => const Color(0xffffba82),
    Studio.cosmos => const Color(0xffceacff),
    Studio.forest => const Color(0xff83efc1),
    Studio.volcano || Studio.benchCopper => const Color(0xffff9874),
    Studio.clockGold || Studio.bundle => const Color(0xffffd875),
    Studio.signatureBadge =>
      isHexApp ? const Color(0xff57ffe0) : const Color(0xffff7298),
    Studio.signatureBuddy =>
      isHexApp ? const Color(0xffffbe65) : const Color(0xff92deff),
    Studio.signatureRelic => const Color(0xff5bfac2),
    Studio.signatureTreasure => const Color(0xffcba0ff),
    Studio.badgeCrown => const Color(0xffffd875),
    Studio.badgePhoenix => const Color(0xffff8a65),
    Studio.badgeKnight => const Color(0xff90caf9),
    Studio.badgePanda => const Color(0xffa5d6a7),
    Studio.buddyRobot => const Color(0xff80deea),
    Studio.buddyCat => const Color(0xffffcc80),
    Studio.buddyOwl => const Color(0xffce93d8),
    Studio.buddyDragon => const Color(0xffef9a9a),
    Studio.relicLantern => const Color(0xffffe082),
    Studio.relicShip => const Color(0xff81d4fa),
    Studio.relicCrystal => const Color(0xffb39ddb),
    Studio.relicPlanet => const Color(0xff80cbc4),
    Studio.benchJade => const Color(0xff83efc1),
    _ => const Color(0xff73e2ff),
  };
}

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  static Future<void> open(BuildContext context) async {
    GameFeedback.button(context);
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ShopScreen()));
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
    shop.addListener(_announce);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) shop.refresh(prices: true);
    });
  }

  @override
  void dispose() {
    shop.removeListener(_announce);
    super.dispose();
  }

  Future<void> _announce() async {
    final item = shop.purchased;
    if (item == null || !mounted || !shop.owns(item)) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    shop.purchased = null;
    if (item == Studio.bundle) {
      await PremiumAccess.showSuccess(context, test: shop.testPremium);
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
        title: Text(
          !kReleaseMode && shop.isTestItem(item)
              ? c.tr(
                  'Test alımı tamamlandı · Ücret alınmadı',
                  'Test purchase complete · No charge',
                )
              : c.tr('Satın alma tamamlandı', 'Purchase complete'),
        ),
        content: Text(
          c.tr(
            'Teşekkürler! ${item.title(c)} artık kullanılabilir.',
            'Thank you! You can now use ${item.title(c)}.',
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
    'not_configured' when !kReleaseMode => c.tr(
      'Test mağazası · Ücret alınmaz',
      'Test shop · No charges',
    ),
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

  Widget _preview(Studio item) {
    if (item.kind == StudioKind.scene) {
      return CustomPaint(
        painter: StudioArt(item),
        child: Center(
          child: SizedBox.square(
            dimension: 120,
            child: isHexApp
                ? GlbMeshIcon(
                    mesh: FreeMesh.load(blueprints.first)
                        .then((model) => model.full),
                    zoom: 1.45,
                  )
                : TrophyThumbnail(
                    assetPath: kBuiltInPuzzles.first.glbAssetPath,
                  ),
          ),
        ),
      );
    }
    if (item.kind == StudioKind.badge ||
        item.kind == StudioKind.buddy ||
        item.kind == StudioKind.relic) {
      return Center(
        child: SizedBox.square(
          dimension: item.isSignature ? 106 : 88,
          child: item.free
              ? const Icon(Icons.block_rounded, color: Colors.white54)
              : StudioCollectible(item: item),
        ),
      );
    }
    return Center(child: StudioDetailPreview(item: item));
  }

  Future<void> _buy(Studio item, String? price) async {
    final bundle = item == Studio.bundle;
    final priceText =
        price ??
        context.tr(
          'Test · ₺${bundle ? 249 : 19}',
          'Test · TRY ${bundle ? 249 : 19}',
        );
    final action = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(Icons.diamond_rounded, color: item.accent, size: 36),
        title: Text(item.title(c)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 112,
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ColoredBox(
                    color: const Color(0xff1a2031),
                    child: bundle
                        ? Center(
                            child: Icon(
                              Icons.diamond_rounded,
                              color: item.accent,
                              size: 56,
                            ),
                          )
                        : _preview(item),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                bundle
                    ? c.tr(
                        'Kalıcı reklamsız oyun ve 28 tasarım. ${shop.remaining} yeni tasarım açılacak. Önceki satın alımlar paket fiyatını düşürmez.\n\nTek ödeme · $priceText',
                        'Permanent ad-free play and 28 designs. ${shop.remaining} new designs will unlock. Earlier purchases do not reduce the price.\n\nOne-time payment · $priceText',
                      )
                    : c.tr(
                        'Bu tasarım $appTitle için geçerlidir. Premium ayrıca satılır.\n\nTek ödeme · $priceText',
                        'Use this design in $appTitle. Premium sold separately.\n\nOne-time payment · $priceText',
                      ),
              ),
              if (!kReleaseMode) ...[
                const SizedBox(height: 8),
                Text(
                  c.tr(
                    'Test satın alma yalnızca geliştirme içindir, ücret alınmaz.',
                    'Test purchase is for development only, no charges apply.',
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xff9ee8ff),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(c.tr('İptal', 'Cancel')),
          ),
          if (!kReleaseMode)
            OutlinedButton.icon(
              key: const ValueKey('shop_test_buy'),
              onPressed: () => Navigator.pop(c, 'test'),
              icon: const Icon(Icons.science_outlined, size: 18),
              label: Text(
                c.tr(
                  'Test alımı · ₺${bundle ? 249 : 19}',
                  'Test · TRY ${bundle ? 249 : 19}',
                ),
              ),
            ),
          if (price != null)
            FilledButton(
              key: const ValueKey('confirm_buy'),
              onPressed: () => Navigator.pop(c, 'play'),
              child: Text(c.tr('Google Play’e geç', 'Continue to Google Play')),
            ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'play' && price != null) {
      await shop.buy(item, price);
    } else if (action == 'test' && !kReleaseMode) {
      await shop.testBuy(item);
    }
  }

  Widget _bundle(BuildContext c) {
    final price = shop.price(Studio.bundle);
    final owned = shop.hasBundle;
    final canOpen =
        !owned &&
        !shop.busy &&
        !shop.blocked(Studio.bundle) &&
        (price != null || !kReleaseMode);
    final label = owned
        ? c.tr('Aktif', 'Active')
        : shop.pending(Studio.bundle)
        ? c.tr('Bekliyor', 'Pending')
        : price ??
              (!kReleaseMode
                  ? c.tr('Test', 'Test')
                  : c.tr('Yakında', 'Coming soon'));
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
              const SizedBox.square(
                dimension: 44,
                child: StudioCollectible(item: Studio.signatureBadge),
              ),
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
              const SizedBox.square(
                dimension: 42,
                child: StudioCollectible(item: Studio.signatureBuddy),
              ),
              const SizedBox.square(
                dimension: 42,
                child: StudioCollectible(item: Studio.signatureRelic),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            c.tr(
              'Reklamsız oyun ve 28 tasarım · Tüm koleksiyonlar',
              'Ad-free play and 28 designs · All collections',
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey('shop_bundle'),
              onPressed: canOpen ? () => _buy(Studio.bundle, price) : null,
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
        if (!kReleaseMode)
          ListenableBuilder(
            listenable: shop,
            builder: (context, _) => shop.hasTests
                ? IconButton(
                    key: const ValueKey('shop_reset_tests'),
                    tooltip: context.tr(
                      'Test satın almaları temizle',
                      'Clear test purchases',
                    ),
                    icon: const Icon(Icons.cleaning_services_outlined),
                    onPressed: shop.busy
                        ? null
                        : () {
                            GameFeedback.button(context);
                            shop.clearTests();
                          },
                  )
                : const SizedBox.shrink(),
          ),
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
                    if ((section == StudioKind.bundle
                            ? item.isSignature
                            : item.kind == section) &&
                        item.free == free)
                      item,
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
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final (kind, title) in [
                        (StudioKind.scene, context.tr('Sahne', 'Scene')),
                        (
                          StudioKind.bundle,
                          isHexApp
                              ? context.tr('Usta Mimar', 'Master Builder')
                              : context.tr('Mücevherler', 'Jewels'),
                        ),
                        (StudioKind.bench, context.tr('Masa', 'Bench')),
                        (StudioKind.clock, context.tr('Saat', 'Clock')),
                        (StudioKind.badge, context.tr('Rozet', 'Badge')),
                        (StudioKind.buddy, context.tr('Yoldaş', 'Buddy')),
                        (StudioKind.relic, context.tr('Yadigar', 'Relic')),
                      ])
                        ChoiceChip(
                          key: ValueKey('category_${kind.name}'),
                          label: Text(title),
                          selected: section == kind,
                          selectedColor: const Color(0xff75e4fa),
                          backgroundColor: const Color(0xff153047),
                          labelStyle: TextStyle(
                            color: section == kind
                                ? Colors.black
                                : Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          showCheckmark: false,
                          onSelected: (_) {
                            GameFeedback.button(context);
                            setState(() => section = kind);
                          },
                        ),
                    ],
                  ),
                  if (section == StudioKind.badge ||
                      section == StudioKind.buddy ||
                      section == StudioKind.relic)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        section == StudioKind.badge
                            ? context.tr(
                                'Oyuncu adının yanında görünür.',
                                'Appears beside your player name.',
                              )
                            : context.tr(
                                'Oyun süresinin yanında görünür.',
                                'Appears beside the game timer.',
                              ),
                        style: const TextStyle(color: Color(0xffbbe7ef)),
                      ),
                    ),
                  if (section == StudioKind.scene ||
                      MediaQuery.sizeOf(context).width < 320)
                    for (final item in items) _card(context, item)
                  else
                    for (var i = 0; i < items.length; i += 2)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _card(context, items[i])),
                          const SizedBox(width: 10),
                          Expanded(
                            child: i + 1 < items.length
                                ? _card(context, items[i + 1])
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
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
        (owned || (!shop.blocked(item) && (price != null || !kReleaseMode)));
    final label = active
        ? c.tr('Uygulandı', 'Equipped')
        : owned
        ? c.tr('Kullan', 'Apply')
        : pending
        ? c.tr('Bekliyor', 'Pending')
        : price == null
        ? (!kReleaseMode
              ? c.tr('Test Satın Al', 'Test Buy')
              : c.tr('Önizleme', 'Preview'))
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
            height: section == StudioKind.scene ? 122 : 108,
            child: RepaintBoundary(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xff1a2031),
                  gradient: item.isSignature
                      ? RadialGradient(
                          radius: .85,
                          colors: [
                            item.accent.withValues(alpha: .23),
                            const Color(0xff091a2a),
                          ],
                        )
                      : null,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _preview(item),
                    if (active)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xee071828),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: item.accent),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            child: Text(
                              c.tr('Seçili', 'Active'),
                              style: TextStyle(
                                color: item.accent,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: section == StudioKind.scene
                  ? WrapAlignment.spaceBetween
                  : WrapAlignment.center,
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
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
                  label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
                  onPressed: available
                      ? () {
                          GameFeedback.button(c);
                          restored = false;
                          if (owned) {
                            shop.select(item);
                          } else {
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
