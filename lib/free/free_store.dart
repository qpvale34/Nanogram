import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'free_model.dart';

class FreeStore {
  FreeStore(this.player) : _prefix = 'free_v1_${Uri.encodeComponent(player)}_';

  final String player;
  final String _prefix;

  static final Map<String, Future<void>> _writeQueues = {};

  String get _lastModelKey => '${_prefix}last_model';

  String _modelKey(String modelId) =>
      '${_prefix}bp_${Uri.encodeComponent(modelId)}';

  Future<void> _persist(Future<bool> write) async {
    if (!await write) {
      throw StateError('Serbest Mod kaydı yazılamadı.');
    }
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final prev = _writeQueues[_prefix] ?? Future<void>.value();
    final next = prev.catchError((_) {}).then((_) => action());
    _writeQueues[_prefix] = next;
    return next.whenComplete(() {
      if (identical(_writeQueues[_prefix], next)) _writeQueues.remove(_prefix);
    });
  }

  Future<void> _drainWrites() async {
    final pending = _writeQueues[_prefix];
    if (pending != null) {
      await pending.catchError((_) {});
    }
  }

  Future<Map<String, Set<Cell>>> load(List<Blueprint> models) async {
    await _drainWrites();
    final prefs = await SharedPreferences.getInstance();
    final result = <String, Set<Cell>>{};

    for (final model in models) {
      final raw = prefs.getString(_modelKey(model.id));
      result[model.id] = _decodeCells(raw, model);
    }
    return result;
  }

  Set<Cell> _decodeCells(String? raw, Blueprint model) {
    if (raw == null || raw.isEmpty) {
      return <Cell>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return <Cell>{};
      }
      final cells = <Cell>{};
      for (final item in decoded) {
        if (item is List && item.length == 3) {
          final x = item[0];
          final y = item[1];
          final z = item[2];
          if (x is int && y is int && z is int) {
            final cell = (x, y, z);
            if (model.cells.containsKey(cell)) {
              cells.add(cell);
            }
          }
        }
      }
      return cells;
    } catch (_) {
      return <Cell>{};
    }
  }

  Future<void> save(Blueprint model, Set<Cell> placed) {
    final snapshot = Set<Cell>.from(placed);
    final modelId = model.id;
    final validCells = snapshot.where(model.cells.containsKey).toList();

    return _enqueue(() async {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        validCells.map((c) => <int>[c.$1, c.$2, c.$3]).toList(),
      );
      await _persist(prefs.setString(_modelKey(modelId), encoded));
    });
  }

  Future<void> delete(Blueprint model) {
    final modelId = model.id;
    return _enqueue(() async {
      final prefs = await SharedPreferences.getInstance();
      await _persist(prefs.remove(_modelKey(modelId)));
      if (prefs.getString(_lastModelKey) == modelId) {
        await _persist(prefs.remove(_lastModelKey));
      }
    });
  }

  Future<void> clear(List<Blueprint> models) {
    final ids = models.map((m) => m.id).toList();
    return _enqueue(() async {
      final prefs = await SharedPreferences.getInstance();
      for (final id in ids) {
        await _persist(prefs.remove(_modelKey(id)));
      }
      await _persist(prefs.remove(_lastModelKey));
    });
  }

  Future<String?> lastModel() async {
    await _drainWrites();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastModelKey);
  }

  Future<void> select(Blueprint model) {
    final modelId = model.id;
    return _enqueue(() async {
      final prefs = await SharedPreferences.getInstance();
      await _persist(prefs.setString(_lastModelKey, modelId));
    });
  }
}
