import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../free/free_store.dart';

class GameDataReset {
  static final changes = ValueNotifier<int>(0);

  static Future<void> clear({required bool hex}) async {
    if (hex) await FreeStore.flushAll();
    final prefs = await SharedPreferences.getInstance();
    final exact = hex
        ? const {'free_player', 'difficulty.hex.hard', 'saved_players:hex'}
        : const {
            'last_player',
            'difficulty.nano.hard',
            'completed_trophies',
            'saved_players:nano',
          };
    final prefixes = hex
        ? [
            'free_v1_',
            'hex_record:',
            'trash:hex_record:',
            'blocks_seen_v1:hex:',
            'stage_reward_v1:hex:',
          ]
        : [
            'record:',
            'trash:record:',
            'best_score_',
            'completed_trophies:',
            'nanogram_run:',
            'nanogram_slot:',
            'nanodoku_v1:',
            'nanodoku_daily:',
            'won:nanodoku_daily:',
            'nanodoku_stars:',
            'nanodoku_records:',
            'nanodoku_league:',
            'nanodoku_premium:',
            'nanodoku_journal:',
            'blocks_seen_v1:nano:',
            'stage_reward_v1:nano:',
            'nano_cup:',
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
