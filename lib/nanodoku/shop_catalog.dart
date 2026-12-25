import 'package:flutter/widgets.dart';

import '../l10n/language.dart';
import 'campaign.dart';
import 'premium_access.dart';
import 'quests.dart';

enum ShopKind { bundle, cat, charm, earring, wing, mask, skin, theme, timer }

class ShopItem {
  const ShopItem(this.kind, this.index, this.trName, this.enName, this.lira);
  final ShopKind kind;
  final int index;
  final String trName, enName;
  // Illustrative development price. Checkout always uses Play's formatted price.
  final int lira;
  String get id => 'nano_${kind.name}_$index';
  String name(BuildContext context) => context.tr(trName, enName);
  bool get paid => lira > 0;
  String? unlockHint(BuildContext c) {
    if (kind == ShopKind.cat && index > 0) {
      final level = catRoster[index].first;
      return c.tr('Bölüm $level ile ücretsiz', 'Free at level $level');
    }
    final yarn = switch (kind) {
      ShopKind.charm => CatJournal.costs[index],
      ShopKind.wing => switch (index) {
        3 => 9,
        4 => 18,
        _ => 0,
      },
      _ => 0,
    };
    return yarn > 0
        ? c.tr('$yarn yumakta açılır', 'Unlock at $yarn yarn')
        : null;
  }

  bool owned(Campaign save) {
    final journal = CatJournal(save);
    final access = PremiumAccess(save);
    return switch (kind) {
      ShopKind.cat => journal.owns(index),
      ShopKind.charm => journal.canEquip(index),
      ShopKind.earring => journal.canEquipEarrings(index),
      ShopKind.wing => journal.canEquipWings(index),
      ShopKind.mask => access.ownsMask(index),
      ShopKind.skin => access.ownsSkin(index),
      ShopKind.theme => access.ownsTheme(index),
      ShopKind.timer => access.ownsTimer,
      ShopKind.bundle => access.active,
    };
  }

  bool selected(Campaign save) {
    final journal = CatJournal(save);
    final access = PremiumAccess(save);
    return switch (kind) {
      ShopKind.cat => journal.favorite == index,
      ShopKind.charm => journal.charm == index,
      ShopKind.earring => journal.earrings == index,
      ShopKind.wing => journal.wings == index,
      ShopKind.mask => access.mask == index,
      ShopKind.skin => access.skin == index,
      ShopKind.theme => access.themeIndex == index,
      ShopKind.timer => access.hideTimer,
      ShopKind.bundle => access.active,
    };
  }

  void toggle(Campaign save) {
    if (!owned(save)) return;
    final journal = CatJournal(save);
    final access = PremiumAccess(save);
    final value = selected(save) ? 0 : index;
    switch (kind) {
      case ShopKind.cat:
        journal.choose(selected(save) ? null : index);
      case ShopKind.charm:
        journal.equip(value);
      case ShopKind.earring:
        journal.equipEarrings(value);
      case ShopKind.wing:
        journal.equipWings(value);
      case ShopKind.mask:
        access.setMask(value);
      case ShopKind.skin:
        access.setSkin(value);
      case ShopKind.theme:
        access.setTheme(value);
      case ShopKind.timer:
        access.setHideTimer(!access.hideTimer);
      case ShopKind.bundle:
        break;
    }
  }
}

const bundle = ShopItem(
  ShopKind.bundle,
  0,
  'Tüm koleksiyon',
  'Full collection',
  249,
);
final shopItems = <ShopItem>[
  bundle,
  for (final (index, island) in catRoster.indexed)
    ShopItem(ShopKind.cat, index, island.cat, island.cat, index == 0 ? 0 : 39),
  const ShopItem(ShopKind.mask, 1, 'Venedik', 'Venice', 29),
  const ShopItem(ShopKind.mask, 2, 'Kelebek', 'Butterfly', 29),
  const ShopItem(ShopKind.mask, 3, 'Tavus', 'Peacock', 29),
  const ShopItem(ShopKind.mask, 4, 'Gece', 'Midnight', 29),
  const ShopItem(ShopKind.mask, 5, 'Kutup', 'Northern lights', 29),
  const ShopItem(ShopKind.mask, 6, 'Anka', 'Phoenix', 29),
  const ShopItem(ShopKind.mask, 7, 'Orkide', 'Orchid', 29),
  const ShopItem(ShopKind.wing, 1, 'Melek', 'Angel', 0),
  const ShopItem(ShopKind.wing, 2, 'Altın', 'Golden', 39),
  const ShopItem(ShopKind.wing, 3, 'Ametist', 'Amethyst', 29),
  const ShopItem(ShopKind.wing, 4, 'Buzul', 'Glacier', 29),
  const ShopItem(ShopKind.wing, 5, 'Sakura', 'Sakura', 39),
  const ShopItem(ShopKind.charm, 1, 'Kalp', 'Heart', 19),
  const ShopItem(ShopKind.charm, 2, 'Kar tanesi', 'Snowflake', 19),
  const ShopItem(ShopKind.charm, 3, 'Çiçek', 'Flower', 19),
  const ShopItem(ShopKind.charm, 4, 'Hilal', 'Moon', 19),
  const ShopItem(ShopKind.charm, 5, 'Elmas', 'Diamond', 19),
  const ShopItem(ShopKind.charm, 6, 'Papyon', 'Bow tie', 0),
  const ShopItem(ShopKind.earring, 1, 'İnci', 'Pearl', 19),
  const ShopItem(ShopKind.earring, 2, 'Altın halka', 'Gold hoop', 19),
  const ShopItem(ShopKind.earring, 3, 'Zümrüt', 'Emerald', 19),
  const ShopItem(ShopKind.earring, 4, 'Yıldız', 'Star', 19),
  const ShopItem(ShopKind.earring, 5, 'Yakut', 'Ruby', 19),
  const ShopItem(ShopKind.skin, 0, 'Klasik', 'Classic', 0),
  const ShopItem(ShopKind.skin, 1, 'Buz', 'Ice', 0),
  const ShopItem(ShopKind.skin, 2, 'Altın', 'Gold', 39),
  const ShopItem(ShopKind.skin, 3, 'Şeker', 'Candy', 39),
  const ShopItem(ShopKind.skin, 4, 'Yıldız', 'Stars', 39),
  for (final t in premiumThemes)
    ShopItem(
      ShopKind.theme,
      t.index,
      t.trName,
      t.enName,
      t.index == 0 ? 0 : 29,
    ),
  const ShopItem(ShopKind.timer, 1, 'Süreyi gizle', 'Hide timer', 19),
];
final shopIds = shopItems
    .where((item) => item.paid)
    .map((item) => item.id)
    .toSet();
