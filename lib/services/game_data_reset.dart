import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../free/free_store.dart';
import 'stage_rewards.dart';

class GameDataReset {
  static final changes = ValueNotifier<int>(0);

  static Future<void> clear({required bool hex}) async {
    if (hex) await FreeStore.flushAll();
    final prefs = await SharedPreferences.getInstance();
    final exact = hex
        ? const {'free_player', 'difficulty.hex.hard'}
        : const {'last_player', 'difficulty.nano.hard', 'completed_trophies'};
    final prefixes = hex
        ? [
            'free_v1_',
            'hex_record:',
            'blocks_seen_v1:hex:',
            StageRewards.prefixFor(hex: true),
          ]
        : [
            'record:',
            'best_score_',
            'completed_trophies:',
            'nanogram_run:',
            'nanogram_slot:',
            'blocks_seen_v1:nano:',
            StageRewards.prefixFor(hex: false),
          ];
    final keys = prefs
        .getKeys()
        .where((key) => exact.contains(key) || prefixes.any(key.startsWith))
        .toList();
    for (final key in keys) {
      if (!await prefs.remove(key)) throw StateError('Reset failed');
    }
    final revision = changes.value.abs() + 1;
    changes.value = hex ? revision : -revision;
  }
}
