import 'package:shared_preferences/shared_preferences.dart';

import '../free/free_store.dart';

class DeletedScore {
  const DeletedScore._(this.key, this.score, this.deletedAt);
  final String key;
  final int score;
  final DateTime deletedAt;
  DateTime get expiresAt => deletedAt.add(const Duration(days: 30));
  String get _storageKey => 'trash:$key:${deletedAt.microsecondsSinceEpoch}';
}

abstract final class ScoreTrash {
  static Future<void> _write(Future<bool> result) async {
    if (!await result) throw StateError('Score storage unavailable');
  }

  static Future<void> move(String key, {DateTime? now}) async {
    final parts = key.split(':');
    if (parts.length != 3 ||
        !const ['record', 'hex_record'].contains(parts.first)) {
      throw ArgumentError.value(key);
    }
    final hex = parts.first == 'hex_record';
    if (hex) await FreeStore.flushAll();
    final prefs = await SharedPreferences.getInstance();
    final score = prefs.getInt(key);
    if (score == null) return;
    var stamp = (now ?? DateTime.now()).toUtc();
    while (prefs.containsKey('trash:$key:${stamp.microsecondsSinceEpoch}')) {
      stamp = stamp.add(const Duration(microseconds: 1));
    }
    final entry = DeletedScore._(key, score, stamp);
    if (hex) await FreeStore(parts[1]).detachRecord(parts[2]);
    // Never remove the live record before the recovery copy has been stored.
    await _write(prefs.setInt(entry._storageKey, score));
    await _write(prefs.remove(key));
  }

  static Future<List<DeletedScore>> list({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final time = now ?? DateTime.now();
    final items = <DeletedScore>[];
    for (final name in prefs.getKeys()) {
      if (!name.startsWith('trash:record:') &&
          !name.startsWith('trash:hex_record:')) {
        continue;
      }
      final parts = name.split(':');
      if (parts.length != 5) continue;
      final stamp = int.tryParse(parts.last);
      final points = prefs.get(name);
      if (stamp == null ||
          stamp < 0 ||
          stamp > DateTime.utc(9999).microsecondsSinceEpoch ||
          points is! int) {
        continue;
      }
      final entry = DeletedScore._(
        parts.sublist(1, 4).join(':'),
        points,
        DateTime.fromMicrosecondsSinceEpoch(stamp, isUtc: true),
      );
      if (time.isBefore(entry.expiresAt)) {
        items.add(entry);
      } else {
        await _write(prefs.remove(name));
      }
    }
    return items..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
  }

  static Future<void> restore(DeletedScore item, {DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.get(item._storageKey) != item.score) return;
    if (!(now ?? DateTime.now()).isBefore(item.expiresAt)) {
      await purge(item);
      throw StateError('Expired score');
    }
    if ((prefs.getInt(item.key) ?? -1) < item.score) {
      await _write(prefs.setInt(item.key, item.score));
    }
    await purge(item);
  }

  static Future<void> purge(DeletedScore item) async {
    final prefs = await SharedPreferences.getInstance();
    await _write(prefs.remove(item._storageKey));
  }
}
