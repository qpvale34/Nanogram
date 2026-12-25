import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../services/game_audio.dart';
import 'campaign.dart';
import 'parlor.dart';
import 'premium_access.dart';
import 'quests.dart';
import 'shop_billing.dart';
import 'shop_catalog.dart';
import 'shop_preview.dart';

export 'premium_access.dart';

class PremiumPage extends StatefulWidget {
  const PremiumPage(this.save, {super.key, this.focusBundle = false});
  final Campaign save;
  final bool focusBundle;
  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  final store = ShopBilling.instance;
  final code = TextEditingController();
  Campaign get save => widget.save;
  PremiumAccess get access => PremiumAccess(save);
  ShopKind? filter;
  bool ownedOnly = false;
  bool invalid = false;
  static const mint = Color(0xff006b61);
  static const gold = Color(0xffffdd91);
  static const bold = TextStyle(fontWeight: FontWeight.w900, color: cocoa);

  @override
  void initState() {
    super.initState();
    store.refresh(loadPrices: true);
  }

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  String category(ShopKind kind) => switch (kind) {
    ShopKind.cat => context.tr('Kediler', 'Cats'),
    ShopKind.charm => context.tr('Kolyeler', 'Pendants'),
    ShopKind.earring => context.tr('Küpeler', 'Earrings'),
    ShopKind.mask => context.tr('Maskeler', 'Masks'),
    ShopKind.wing => context.tr('Kanatlar', 'Wings'),
    ShopKind.skin => context.tr('Bloklar', 'Blocks'),
    ShopKind.theme => context.tr('Temalar', 'Themes'),
    ShopKind.timer => context.tr('Oyun', 'Game'),
    ShopKind.bundle => 'Premium Shop',
  };

  String price(ShopItem item) {
    if (!item.owned(save) &&
        (store.pending.contains(item.id) ||
            store.pending.contains(bundle.id))) {
      return context.tr('Bekliyor', 'Pending');
    }
    if (item.owned(save)) {
      if (item.kind == ShopKind.bundle) return context.tr('Sende', 'Owned');
      if (item.selected(save)) return context.tr('Seçili', 'Equipped');
      return item.paid
          ? context.tr('Kullan', 'Equip')
          : context.tr('Ücretsiz', 'Free');
    }
    return store.prices[item.id] ??
        (kReleaseMode
            ? context.tr('Mevcut değil', 'Unavailable')
            : context.tr('Test · ₺${item.lira}', 'Test · TRY ${item.lira}'));
  }

  String status() => switch (store.status) {
    'ready' => context.tr(
      'Google Play · Alımlar güncel',
      'Google Play · Purchases synced',
    ),
    'loading' || 'idle' => context.tr(
      'Google Play kontrol ediliyor…',
      'Checking Google Play…',
    ),
    'pending' ||
    'checkout' => context.tr('Ödeme onayı bekleniyor', 'Waiting for payment'),
    'cancelled' => context.tr('Ödeme iptal edildi', 'Payment cancelled'),
    'unavailable' => context.tr(
      'Fiyat değişmiş olabilir. Geri yükle ile yenile.',
      'Price may have changed. Restore to refresh.',
    ),
    'verification' => context.tr(
      'Alım doğrulanamadı. Tekrar yükle.',
      'Verification failed. Restore purchases.',
    ),
    'not_configured' when !kReleaseMode => context.tr(
      'Test mağazası · Para çekilmez',
      'Test shop · No charges',
    ),
    _ => context.tr(
      'Play bağlantısı yok. Tekrar dene.',
      'Play unavailable. Try again.',
    ),
  };

  Future<void> select(ShopItem item) async {
    if (item.owned(save)) {
      if (item.kind == ShopKind.bundle) return;
      setState(() => item.toggle(save));
      GameAudio.play(
        item.kind == ShopKind.cat ? 'nano_voice_${item.index}' : 'nano_prize',
      );
      return;
    }
    final tr = context.tr;
    final playPrice = store.prices[item.id];
    final hint = item.unlockHint(context);
    final isBundle = item.kind == ShopKind.bundle;
    final pieces = shopItems
        .where((i) => i.paid && i != bundle && !i.owned(save))
        .length;
    final action = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: cream,
        surfaceTintColor: Colors.transparent,
        scrollable: true,
        title: Text(
          item.name(context),
          textAlign: TextAlign.center,
          style: bold.copyWith(fontSize: 22),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShopPreview(item, save: save, size: 142),
            if (item.kind == ShopKind.cat)
              IconButton.filledTonal(
                onPressed: () => GameAudio.play('nano_voice_${item.index}'),
                icon: const Icon(Icons.volume_up_rounded),
                tooltip: tr('Sesini dinle', 'Play voice'),
              ),
            Text(
              isBundle
                  ? (pieces == 0
                        ? tr(
                            'Kalıcı reklamsız oyun ve tüm özelleştirmeler dahildir.',
                            'Includes permanent ad-free play and all customization.',
                          )
                        : tr(
                            'Kalıcı reklamsız oyun + $pieces yeni ürün açılır. Önceki alımlar paket fiyatından düşülmez.',
                            'Permanent ad-free play + $pieces new items. Previous purchases do not reduce the bundle price.',
                          ))
                  : tr('Tek seferlik · Kalıcı', 'One time · Permanent'),
              textAlign: TextAlign.center,
              style: bold,
            ),
            if (item.kind == ShopKind.cat)
              Text(
                tr(
                  'Kediyi açar. Bölüm ilerlemen değişmez.',
                  'Unlocks the cat. Level progress stays the same.',
                ),
                style: const TextStyle(color: cocoa),
                textAlign: TextAlign.center,
              ),
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(hint, style: blend()),
              ),
            const SizedBox(height: 14),
            if (playPrice != null)
              FilledButton.icon(
                key: const ValueKey('shop_play_buy'),
                onPressed: () => Navigator.pop(dialog, 'play'),
                icon: const Icon(Icons.shop_rounded),
                label: Text('Google Play · $playPrice'),
              ),
            if (!kReleaseMode) ...[
              FilledButton(
                key: const ValueKey('shop_test_buy'),
                style: FilledButton.styleFrom(
                  backgroundColor: berry,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(dialog, 'test'),
                child: Text(
                  tr(
                    'Test alımı · ₺${item.lira}',
                    'Test purchase · TRY ${item.lira}',
                  ),
                ),
              ),
              Text(
                tr(
                  'Testte para çekilmez. Yalnızca bu profil.',
                  'No charge. This profile only.',
                ),
                style: const TextStyle(color: cocoa, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ] else if (playPrice == null)
              Text(status(), style: const TextStyle(color: cocoa)),
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              style: TextButton.styleFrom(foregroundColor: cocoa),
              child: Text(tr('Vazgeç', 'Cancel')),
            ),
          ],
        ),
      ),
    );
    if (!mounted ||
        action == null ||
        item.owned(save) ||
        store.pending.contains(item.id)) {
      return;
    }
    if (action == 'play' && playPrice != null) {
      await store.purchase(item, playPrice);
    } else if (!kReleaseMode &&
        action == 'test' &&
        await access.simulate(item.id)) {
      if (!mounted) return;
      setState(() {
        if (!isBundle) item.toggle(save);
      });
      GameAudio.play('nano_prize');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Test alımı tamamlandı · Ücret alınmadı',
              'Test purchase complete · No charge',
            ),
          ),
        ),
      );
    }
  }

  TextStyle blend() => bold.copyWith(color: mint);

  Widget tile(ShopItem item) {
    final equipped = item.selected(save);
    final owned = item.owned(save);
    final hint = item.unlockHint(context);
    final colors = const [
      Color(0xffffe3c9),
      Color(0xffeae2ff),
      Color(0xffd4f4eb),
      Color(0xffffe1ea),
    ];
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(21),
        side: BorderSide(
          color: equipped ? mint : const Color(0xfff3e5dd),
          width: 2,
        ),
      ),
      child: InkWell(
        key: ValueKey(item.id),
        onTap:
            !owned &&
                (store.pending.contains(item.id) ||
                    store.pending.contains(bundle.id) ||
                    store.busy ||
                    store.status == "checkout")
            ? null
            : () => select(item),
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: colors[(item.index + item.kind.index) % 4],
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Center(child: ShopPreview(item, save: save, size: 91)),
                    if (equipped)
                      const Positioned(
                        right: 4,
                        top: 4,
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: mint,
                          size: 20,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 7),
              Text(
                item.name(context),
                style: bold,
                textAlign: TextAlign.center,
              ),
              if (hint != null && !owned)
                Text(
                  hint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: mint, fontSize: 11),
                ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: owned ? const Color(0xffd9f6ee) : gold,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  price(item),
                  textAlign: TextAlign.center,
                  style: owned ? blend() : bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget banner() {
    final tr = context.tr;
    final bundleOwned = access.active;
    final left = shopItems
        .where((i) => i.paid && i != bundle && !i.owned(save))
        .length;
    return Material(
      color: const Color(0xff463263),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: widget.focusBundle
            ? const BorderSide(color: gold, width: 2.5)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey(bundle.id),
        onTap: bundleOwned || store.pending.isNotEmpty
            ? null
            : () => select(bundle),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bundleOwned ? 'Premium' : bundle.name(context),
                      style: bold.copyWith(fontSize: 21, color: Colors.white),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      bundleOwned
                          ? tr(
                              'Reklamsız oyun + tüm özelleştirmeler aktif',
                              'Ad-free play + all customization active',
                            )
                          : (left == 0
                                ? tr(
                                    'Kalıcı reklamsız oyun + tüm özelleştirmeler',
                                    'Permanent ad-free play + all customization',
                                  )
                                : tr(
                                    'Reklamsız oyun + $left ürün · Tek seferlik',
                                    'Ad-free play + $left items · One time',
                                  )),
                      style: const TextStyle(color: Color(0xffffead3)),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: gold,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Text(
                        bundleOwned ? tr('Sende', 'Owned') : price(bundle),
                        style: bold,
                      ),
                    ),
                  ],
                ),
              ),
              ShopPreview(bundle, save: save, size: 108),
            ],
          ),
        ),
      ),
    );
  }

  Widget controls() {
    final tr = context.tr;
    return Column(
      children: [
        TextButton.icon(
          onPressed: () {
            setState(() {
              access.resetToOriginal();
              final j = CatJournal(save);
              j.choose(null);
              j.equip(0);
              j.equipEarrings(0);
              j.equipWings(0);
            });
          },
          icon: const Icon(Icons.restart_alt),
          label: Text(tr('Görünümü sıfırla', 'Reset appearance')),
        ),
        if (!kReleaseMode)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Text(tr('Geliştirici testi', 'Developer test'), style: bold),
                  TextField(
                    key: const ValueKey('nano_premium_code'),
                    controller: code,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: tr('Koleksiyon kodu', 'Collection code'),
                      errorText: invalid
                          ? tr('Geçersiz kod', 'Invalid code')
                          : null,
                    ),
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      TextButton(
                        key: const ValueKey('nano_premium_activate'),
                        onPressed: () {
                          FocusScope.of(context).unfocus();
                          setState(() {
                            invalid = !access.activate(code.text);
                            code.clear();
                          });
                        },
                        child: Text(tr('Tümünü aç', 'Unlock all')),
                      ),
                      TextButton(
                        key: const ValueKey('shop_reset_tests'),
                        onPressed: () => setState(access.resetTests),
                        child: Text(
                          tr('Test alımlarını sil', 'Clear test purchases'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (_, _) {
      final tr = context.tr;
      final groups = ShopKind.values
          .skip(1)
          .where((kind) => filter == null || filter == kind);
      final visible = shopItems.where(
        (i) => i.kind != ShopKind.bundle && (!ownedOnly || i.owned(save)),
      );
      return Theme(
        data: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: berry,
            primary: berry,
            surface: Colors.white,
          ),
          scaffoldBackgroundColor: cream,
          appBarTheme: const AppBarTheme(
            backgroundColor: cream,
            foregroundColor: cocoa,
            surfaceTintColor: Colors.transparent,
          ),
        ),
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Premium Shop', style: bold),
            centerTitle: true,
            actions: [
              IconButton(
                key: const ValueKey('shop_restore'),
                tooltip: tr('Alımları geri yükle', 'Restore purchases'),
                onPressed: store.busy
                    ? null
                    : () async {
                        await store.refresh(loadPrices: true);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(status())));
                        }
                      },
                icon: const Icon(Icons.restore_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        status(),
                        style: const TextStyle(color: cocoa, fontSize: 13),
                      ),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          for (final kind in <ShopKind?>[
                            null,
                            ...ShopKind.values.skip(1),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                showCheckmark: false,
                                label: Text(
                                  kind == null
                                      ? tr('Tümü', 'All')
                                      : category(kind),
                                ),
                                key: ValueKey(
                                  'shop_filter_${kind?.name ?? "all"}',
                                ),
                                selected: filter == kind && !ownedOnly,
                                onSelected: (_) => setState(() {
                                  filter = kind;
                                  ownedOnly = false;
                                }),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        key: ValueKey((filter, ownedOnly)),
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (filter == null && !ownedOnly) banner(),
                            if (filter == null)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: FilterChip(
                                  selected: ownedOnly,
                                  label: Text(tr('Sahip olduklarım', 'Owned')),
                                  onSelected: (v) =>
                                      setState(() => ownedOnly = v),
                                ),
                              ),
                            for (final kind in groups)
                              if (visible.any((i) => i.kind == kind)) ...[
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    2,
                                    12,
                                    0,
                                    10,
                                  ),
                                  child: Text(
                                    category(kind),
                                    style: bold.copyWith(fontSize: 19),
                                  ),
                                ),
                                LayoutBuilder(
                                  builder: (_, box) {
                                    final n = box.maxWidth >= 490
                                        ? 3
                                        : box.maxWidth >= 272
                                        ? 2
                                        : 1;
                                    return Wrap(
                                      spacing: 10,
                                      runSpacing: 10,
                                      children: [
                                        for (final item in visible.where(
                                          (i) => i.kind == kind,
                                        ))
                                          SizedBox(
                                            width:
                                                (box.maxWidth - 10 * (n - 1)) /
                                                n,
                                            child: tile(item),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            if (filter == null) controls(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
