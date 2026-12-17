import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_score.dart';
import 'free_model.dart';

class HexRun {
  Set<Cell> placed = {};
  int seconds = 0, errors = 0;
  int? best;
  bool legacyWin = false;
  bool demo = false;
  bool get won => legacyWin;
  int get score => demo
      ? 0
      : gameScore(correct: placed.length, errors: errors, seconds: seconds);
  void restart() {
    placed = {};
    demo = false;
    seconds = errors = 0;
  }
}

class FreeStore {
  FreeStore(this.player) : _prefix = 'free_v1_${Uri.encodeComponent(player)}_';

  final String player;
  final String _prefix;

  static final Map<String, Future<void>> _writeQueues = {};

  String get _lastModelKey => '${_prefix}last_model';
  String get _cupKey => '${_prefix}cup';

  String get _cupScoreKey => '${_prefix}cup_score';

  String _modelKey(String modelId) =>
      '${_prefix}bp_${Uri.encodeComponent(modelId)}';

  Future<void> _persist(Future<bool> write) async {
    if (!await write) {
      throw StateError('Hekzagram 3D kaydı yazılamadı.');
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

  static Future<void> flushAll() async {
    while (_writeQueues.isNotEmpty) {
      await Future.wait(_writeQueues.values.toList());
    }
  }

  Future<void> _drainWrites() async {
    final pending = _writeQueues[_prefix];
    if (pending != null) {
      await pending.catchError((_) {});
    }
  }

  String _recordKey(String id) => 'hex_record:$player:$id';
  String _legacyKey(String id) => '${_prefix}won_$id';

  Future<Map<String, Set<Cell>>> load(List<Blueprint> models) async =>
      (await loadRuns(models)).map((id, run) => MapEntry(id, run.placed));

  Future<Map<String, HexRun>> loadRuns(List<Blueprint> models) async {
    await _drainWrites();
    final prefs = await SharedPreferences.getInstance();
    final result = <String, HexRun>{};
    for (final b in models) {
      final best = prefs.getInt(_recordKey(b.id));
      final wonFlag = prefs.getBool(_legacyKey(b.id));
      final run = HexRun()
        ..best = best
        ..legacyWin = wonFlag ?? (best != null);
      result[b.id] = run;
      final raw = prefs.getString(_modelKey(b.id));
      if (raw == null) continue;
      dynamic data;
      try {
        data = jsonDecode(raw);
      } on FormatException {
        continue;
      }
      // Older saves contain only the coordinate list. Count finished models
      // towards the cup without inventing a timed leaderboard entry.
      final cells = data is Map ? data['cells'] : data;
      if (cells is! List) continue;
      for (final item in cells) {
        if (item case [int x, int y, int z]) {
          if (b.cells.containsKey((x, y, z))) run.placed.add((x, y, z));
        }
      }
      if (data is Map) {
        run.demo = data['demo'] == true && run.placed.length == b.cells.length;
        if (data['seconds'] case int n when n >= 0) run.seconds = n;
        if (data['errors'] case int n when n >= 0) run.errors = n;
      }
      if (run.placed.length == b.cells.length && b.cells.isNotEmpty) {
        if (!run.legacyWin) {
          await _persist(prefs.setBool(_legacyKey(b.id), true));
          run.legacyWin = true;
        }
        if (data is Map &&
            data['recordDeleted'] != true &&
            !run.demo &&
            (run.best == null || run.score > run.best!)) {
          // Recover if the app exited between the save and the record write.
          run.best = run.score;
          await _persist(prefs.setInt(_recordKey(b.id), run.score));
        }
      }
    }
    return result;
  }

  Future<void> save(
    Blueprint model,
    Set<Cell> placed, {
    int seconds = 0,
    int errors = 0,
    bool demo = false,
  }) {
    final cells = placed
        .where(model.cells.containsKey)
        .map((c) => [c.$1, c.$2, c.$3])
        .toList();
    return _enqueue(() async {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode({
        'cells': cells,
        'seconds': seconds,
        'errors': errors,
        if (demo) 'demo': true,
      });
      await _persist(prefs.setString(_modelKey(model.id), encoded));
      if (cells.isNotEmpty && cells.length == model.cells.length) {
        await _persist(prefs.setBool(_legacyKey(model.id), true));
        if (demo) return;
        final key = _recordKey(model.id);
        final score = gameScore(
          correct: cells.length,
          errors: errors,
          seconds: seconds,
        );
        if (score > (prefs.getInt(key) ?? -1)) {
          await _persist(prefs.setInt(key, score));
        }
      }
    });
  }

  // A completed save can repair interrupted score writes on load. Preserve
  // the win but don't let that repair undo an intentional leaderboard deletion.
  Future<void> detachRecord(String id) => _enqueue(() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_legacyKey(id))) {
      await _persist(prefs.setBool(_legacyKey(id), true));
    }
    final raw = prefs.getString(_modelKey(id));
    if (raw == null) return;
    try {
      final data = jsonDecode(raw);
      if (data is Map<String, dynamic>) {
        data['recordDeleted'] = true;
        await _persist(prefs.setString(_modelKey(id), jsonEncode(data)));
      }
    } on FormatException {
      // Corrupt model saves aren't used for score recovery.
    }
  });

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

  Future<void> finishCampaign(List<Blueprint> models, {int? score}) {
    final ids = models.map((m) => m.id).toList();
    return _enqueue(() async {
      final prefs = await SharedPreferences.getInstance();
      final points = score ?? prefs.getInt(_recordKey(ids.last)) ?? 0;
      await _persist(prefs.setInt(_cupScoreKey, points));
      await _persist(prefs.setBool(_cupKey, true));
      for (final id in ids) {
        await _persist(prefs.remove(_modelKey(id)));
        await _persist(prefs.setBool(_legacyKey(id), false));
      }
      await _persist(prefs.remove(_lastModelKey));
    });
  }

  Future<int?> cupScore() async {
    await _drainWrites();
    return (await SharedPreferences.getInstance()).getInt(_cupScoreKey);
  }

  Future<bool> hasCup() async {
    await _drainWrites();
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_cupKey) ?? false;
  }

  Future<void> clear(List<Blueprint> models) {
    final ids = models.map((m) => m.id).toList();
    return _enqueue(() async {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys().where(
        (key) => key.startsWith('trash:hex_record:$player:'),
      )) {
        await _persist(prefs.remove(key));
      }
      for (final id in ids) {
        await _persist(prefs.remove(_modelKey(id)));
        await _persist(prefs.remove(_recordKey(id)));
        await _persist(prefs.remove(_legacyKey(id)));
      }
      await _persist(prefs.remove(_lastModelKey));
      await _persist(prefs.remove(_cupKey));
      await _persist(prefs.remove(_cupScoreKey));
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
