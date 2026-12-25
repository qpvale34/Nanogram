import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../services/game_audio.dart';
import 'campaign.dart';
import 'motion.dart';
import 'cat.dart';
import 'premium.dart';
import 'quests.dart';
import 'wardrobe.dart';

const _mint = Color(0xff72f6e1);
const _gold = Color(0xffffd58a);

class CatCollection extends StatefulWidget {
  const CatCollection(this.journal, {super.key});
  final CatJournal journal;

  @override
  State<CatCollection> createState() => _CatCollectionState();
}

class _CatCollectionState extends State<CatCollection>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _openPremium() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => PremiumPage(widget.journal.save)));
    if (mounted) setState(() {});
  }

  Widget _title(String text, String count) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
        ),
        Text(
          count,
          style: const TextStyle(color: _gold, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );

  Widget _tile({
    required String id,
    String cue = 'nano_prize',
    required String label,
    required Widget child,
    required bool selected,
    required Color tint,
    required VoidCallback? action,
  }) {
    return Semantics(
      selected: selected,
      button: true,
      enabled: action != null,
      child: Material(
        color: selected ? tint.withValues(alpha: .17) : const Color(0xff152c42),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: selected ? tint : Colors.white12, width: 1.4),
        ),
        child: InkWell(
          key: ValueKey(id),
          onTap: action == null
              ? null
              : () {
                  GameAudio.play(cue);
                  action();
                },
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 9),
                child: Column(
                  children: [
                    Center(
                      child: selected
                          ? Reaction(Beat.reward, child: child)
                          : child,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: action == null ? Colors.white70 : Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected || action == null)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Icon(
                    selected ? Icons.check_circle_rounded : Icons.lock_rounded,
                    color: selected ? tint : Colors.white70,
                    size: 16,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _grid(int count, Widget Function(int i) tile) => LayoutBuilder(
    builder: (_, box) {
      final n = box.maxWidth < 280 ? 2 : 3;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < count; i++)
            SizedBox(width: (box.maxWidth - 8 * (n - 1)) / n, child: tile(i)),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final journal = widget.journal;
    final tasks = journal.tasks(DateTime.now());
    final selected = journal.favorite;
    final charm = journal.charm;
    final wings = journal.wings;
    final earrings = journal.earrings;
    final previewIndex = selected ?? companionAt(journal.save.unlocked);
    final previewName = catRoster[previewIndex].cat;
    void listen() => GameAudio.play('nano_voice_$previewIndex');
    final labels = [
      context.tr('Bir bulmaca çöz', 'Solve a puzzle'),
      context.tr('Hatasız bitir', 'Finish without mistakes'),
      context.tr('İpucu almadan bitir', 'Finish without hints'),
    ];
    final names = [
      context.tr('Süssüz', 'None'),
      context.tr('Kalp', 'Heart'),
      context.tr('Kar tanesi', 'Snowflake'),
      context.tr('Çiçek', 'Flower'),
      context.tr('Hilal', 'Moon'),
      context.tr('Elmas', 'Diamond'),
      context.tr('Papyon', 'Bow tie'),
    ];
    final next = List.generate(
      charms.length,
      (i) => i,
    ).indexWhere((i) => !journal.canEquip(i));
    return Scaffold(
      backgroundColor: const Color(0xff071524),
      appBar: AppBar(
        title: Text(context.tr('Kedi evi', 'Cat house')),
        actions: [
          IconButton(
            tooltip: context.tr('Sesini dinle', 'Hear meow'),
            onPressed: listen,
            icon: Tabby(
              index: previewIndex,
              size: 44,
              charm: charm,
              wings: wings,
              mask: journal.mask,
              earrings: earrings,
            ),
          ),
        ],
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 8, bottom: 14),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        colors: [Color(0xff14344d), Color(0xff192344)],
                      ),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: listen,
                          child: Tabby(
                            size: 94,
                            happy: true,
                            index: previewIndex,
                            charm: charm,
                            wings: wings,
                            earrings: earrings,
                            mask: journal.mask,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                previewName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 4),
                              TextButton.icon(
                                key: const ValueKey('nano_listen'),
                                onPressed: listen,
                                icon: const Icon(
                                  Icons.volume_up_rounded,
                                  size: 19,
                                ),
                                label: Text(
                                  context.tr('Sesini dinle', 'Hear meow'),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: _mint,
                                  padding: EdgeInsets.zero,
                                ),
                              ),

                              const SizedBox(height: 8),
                              FilledButton.tonalIcon(
                                onPressed: _openPremium,
                                style: FilledButton.styleFrom(
                                  backgroundColor: _gold.withValues(alpha: .18),
                                  foregroundColor: _gold,
                                  visualDensity: VisualDensity.compact,
                                ),
                                icon: const Icon(
                                  Icons.diamond_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  context.tr('Premium Shop', 'Premium Shop'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        colors: [Color(0xff184452), Color(0xff182648)],
                      ),
                    ),
                    child: Column(
                      children: [
                        _title(
                          context.tr('Günlük görevler', 'Daily quests'),
                          context.tr(
                            '${journal.yarn} yumak',
                            '${journal.yarn} yarn',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.tr(
                            'Günlük görevlerden en fazla 3 yumak kazanırsın. Aksesuarlar açılırken yumak harcanmaz.',
                            'Earn up to 3 yarn from daily quests. Unlocking accessories never spends your yarn.',
                          ),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (var i = 0; i < labels.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                Icon(
                                  tasks[i]
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: tasks[i] ? _mint : Colors.white54,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(child: Text(labels[i])),
                                Text(
                                  tasks[i] ? '✓' : '+1',
                                  style: const TextStyle(
                                    color: _gold,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const Divider(height: 22, color: Colors.white12),
                        Text(
                          next < 0
                              ? context.tr(
                                  'Tüm kolyeler senin!',
                                  'All pendants unlocked!',
                                )
                              : context.tr(
                                  '${names[next]} için ${CatJournal.costs[next] - journal.yarn} yumak daha',
                                  '${CatJournal.costs[next] - journal.yarn} more yarn for ${names[next]}',
                                ),
                          style: const TextStyle(
                            color: _gold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: next < 0
                              ? 1
                              : journal.yarn / CatJournal.costs[next],
                          color: _gold,
                          backgroundColor: Colors.white12,
                        ),
                      ],
                    ),
                  ),
                  _title(
                    context.tr('Kedilerim', 'My cats'),
                    '${catRoster.asMap().keys.where(journal.owns).length} / ${catRoster.length}',
                  ),
                  _grid(catRoster.length, (i) {
                    final island = catRoster[i];
                    final open = journal.owns(i);
                    return _tile(
                      id: 'nano_pick_$i',
                      cue: 'nano_voice_$i',
                      selected: selected == i,
                      tint: island.tint,
                      label: open
                          ? island.cat
                          : context.tr(
                              'Bölüm ${island.first}',
                              'Level ${island.first}',
                            ),
                      child: Opacity(
                        opacity: open ? 1 : .55,
                        child: Tabby(
                          size: 68,
                          index: i,
                          charm: open ? charm : 0,
                          wings: open ? wings : 0,
                          earrings: open ? earrings : 0,
                          mask: open ? journal.mask : 0,
                        ),
                      ),
                      action: open
                          ? () => setState(() => journal.choose(i))
                          : _openPremium,
                    );
                  }),
                  TextButton.icon(
                    onPressed: selected == null
                        ? null
                        : () => setState(() => journal.choose(null)),
                    style: TextButton.styleFrom(
                      foregroundColor: _mint,
                      disabledForegroundColor: _mint,
                    ),
                    icon: Icon(
                      selected == null
                          ? Icons.check_circle_rounded
                          : Icons.swap_horiz_rounded,
                      size: 18,
                    ),
                    label: Text(
                      context.tr(
                        'Her adada kendi kedisi',
                        'Use each island’s cat',
                      ),
                    ),
                  ),
                  _title(
                    context.tr('Küpeler', 'Earrings'),
                    '${List.generate(CatJournal.earringCount, (i) => i).where(journal.canEquipEarrings).length - 1} / ${CatJournal.earringCount - 1}',
                  ),
                  _grid(CatJournal.earringCount, (i) {
                    final open = journal.canEquipEarrings(i);
                    final earringNames = [
                      context.tr('Yok', 'None'),
                      context.tr('İnci', 'Pearl'),
                      context.tr('Altın halka', 'Gold hoop'),
                      context.tr('Zümrüt', 'Emerald'),
                      context.tr('Yıldız', 'Star'),
                      context.tr('Yakut', 'Ruby'),
                    ];
                    return _tile(
                      id: 'nano_earring_$i',
                      selected: i == earrings,
                      tint: _mint,
                      label: open ? earringNames[i] : 'Premium',
                      action: open
                          ? () => setState(() => journal.equipEarrings(i))
                          : _openPremium,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 4),
                        child: Earring(i, 36),
                      ),
                    );
                  }),
                  _title(
                    context.tr('Kolye ve papyon', 'Pendants & bow tie'),
                    '${List.generate(charms.length, (i) => i).where(journal.canEquip).length - 1} / ${charms.length - 1}',
                  ),
                  _grid(charms.length, (i) {
                    final open = journal.canEquip(i);
                    final cost = CatJournal.costs[i];
                    return _tile(
                      id: 'nano_charm_$i',
                      selected: i == charm,
                      tint: charms[i].$2,
                      label: open
                          ? names[i]
                          : context.tr('$cost yumak', '$cost yarn'),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 4),
                        child: i == 6
                            ? Tabby(index: previewIndex, size: 40, charm: 6)
                            : Pendant(i, 36),
                      ),
                      action: open
                          ? () => setState(() => journal.equip(i))
                          : _openPremium,
                    );
                  }),
                  _title(
                    context.tr('Kanatlar', 'Wings'),
                    '${[1, 2, 3, 4, 5].where(journal.canEquipWings).length} / 5',
                  ),
                  _grid(6, (i) {
                    final open = journal.canEquipWings(i);
                    final paid = i == 2 || i == 5;
                    final wingNames = [
                      context.tr('Kanatsız', 'None'),
                      context.tr('Melek', 'Angel'),
                      context.tr('Altın', 'Golden'),
                      context.tr('Ametist', 'Amethyst'),
                      context.tr('Buzul', 'Glacier'),
                      context.tr('Sakura', 'Sakura'),
                    ];
                    return _tile(
                      id: 'nano_wing_$i',
                      selected: i == wings,
                      tint: i == 2 ? _gold : _mint,
                      label: open
                          ? wingNames[i]
                          : paid
                          ? 'Premium'
                          : context.tr(
                              '${i == 3 ? 9 : 18} yumak',
                              '${i == 3 ? 9 : 18} yarn',
                            ),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 4),
                        child: i == 0
                            ? const Icon(
                                Icons.block_rounded,
                                size: 32,
                                color: Colors.white54,
                              )
                            : SizedBox.square(
                                dimension: 48,
                                child: CustomPaint(painter: WingPainter(i)),
                              ),
                      ),
                      action: open
                          ? () => setState(() => journal.equipWings(i))
                          : _openPremium,
                    );
                  }),
                  const SizedBox(height: 12),
                  Wardrobe(
                    access: PremiumAccess(journal.save),
                    accent: _mint,
                    onChanged: () => setState(() {}),
                    onLocked: _openPremium,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
