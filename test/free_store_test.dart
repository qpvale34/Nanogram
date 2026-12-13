import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_model.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_store.dart';
import 'package:reklam_getirisi_uygulamasi/models/nonogram_puzzle.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'unrelated_key': 'keep_me',
      'main_mode_progress': 42,
    });
  });

  Blueprint makeBlueprint(String id, List<Cell> coords) {
    return Blueprint(id, 'Title $id', {
      for (final c in coords)
        c: (OreType.values.first, BlockShape.values.first, 0),
    });
  }

  test('save and reload round-trip, ignoring corrupted data', () async {
    final bp1 = makeBlueprint('bp1', [(0, 0, 0), (1, 0, 0), (0, 1, 0)]);
    final bp2 = makeBlueprint('bp2', [(2, 2, 2)]);
    final store = FreeStore('Alice');

    await store.save(bp1, {(0, 0, 0), (1, 0, 0), (9, 9, 9)});
    await store.select(bp1);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'free_v1_${Uri.encodeComponent('Alice')}_bp_${Uri.encodeComponent('bp2')}',
      'not-valid-json{{{',
    );

    final loaded = await store.load([bp1, bp2]);
    expect(loaded['bp1'], {(0, 0, 0), (1, 0, 0)});
    expect(loaded['bp2'], isEmpty);
    expect(await store.lastModel(), 'bp1');
  });

  test('delete and clear isolate players and keep unrelated prefs', () async {
    final bp1 = makeBlueprint('bp1', [(0, 0, 0)]);
    final bp2 = makeBlueprint('bp2', [(1, 1, 1)]);
    final alice = FreeStore('Alice');
    final bob = FreeStore('Bob');

    await alice.save(bp1, {(0, 0, 0)});
    await alice.save(bp2, {(1, 1, 1)});
    await alice.select(bp1);
    await bob.save(bp1, {(0, 0, 0)});
    await bob.select(bp1);

    await alice.delete(bp1);
    var aliceLoaded = await alice.load([bp1, bp2]);
    expect(aliceLoaded['bp1'], isEmpty);
    expect(aliceLoaded['bp2'], {(1, 1, 1)});
    expect(await alice.lastModel(), isNull);

    await alice.clear([bp1, bp2]);
    aliceLoaded = await alice.load([bp1, bp2]);
    expect(aliceLoaded['bp2'], isEmpty);

    final bobLoaded = await bob.load([bp1]);
    expect(bobLoaded['bp1'], {(0, 0, 0)});
    expect(await bob.lastModel(), 'bp1');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('unrelated_key'), 'keep_me');
    expect(prefs.getInt('main_mode_progress'), 42);
  });

  test(
    'overlapping quick writes are ordered and snapshot synchronously',
    () async {
      final bp = makeBlueprint('bp', [(0, 0, 0), (1, 0, 0), (2, 0, 0)]);
      final storeA = FreeStore('Alice');
      final storeB = FreeStore('Alice');

      final mutable = <Cell>{(0, 0, 0)};
      final f1 = storeA.save(bp, mutable);
      mutable.add((1, 0, 0));
      final f2 = storeB.save(bp, mutable);
      mutable.clear();

      await Future.wait([f1, f2]);

      final loaded = await storeA.load([bp]);
      expect(loaded['bp'], {(0, 0, 0), (1, 0, 0)});
    },
  );

  test('Legacy wins unlock stages without a fabricated score', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('free_v1_ADA_bp_old', '[[0,0,0]]');
    final model = makeBlueprint('old', [(0, 0, 0)]);
    final store = FreeStore('ADA');
    final old = (await store.loadRuns([model]))['old']!;
    expect(old.won, isTrue);
    expect(old.best, isNull);
    await store.delete(model);
    expect((await store.loadRuns([model]))['old']!.won, isTrue);
    expect(prefs.containsKey('hex_record:ADA:old'), isFalse);
  });

  test(
    'Timed state, errors, personal best and clear remain player-specific',
    () async {
      final model = makeBlueprint('house', [(0, 0, 0), (1, 0, 0)]);
      final store = FreeStore('ADA');
      await store.save(model, {(0, 0, 0)}, seconds: 9, errors: 1);
      final attempt = (await store.loadRuns([model]))['house']!;
      expect(attempt.score, 32);
      expect(attempt.won, isFalse);
      await store.save(model, model.cells.keys.toSet(), seconds: 11, errors: 1);
      await store.save(
        model,
        model.cells.keys.toSet(),
        seconds: 900,
        errors: 3,
      );
      final last = (await store.loadRuns([model]))['house']!;
      expect(last.score, 0);
      expect(last.best, 128);
      final other = FreeStore('ECE');
      await other.save(model, model.cells.keys.toSet(), seconds: 2);
      await store.clear([model]);
      expect((await store.loadRuns([model]))['house']!.won, isFalse);
      expect((await other.loadRuns([model]))['house']!.best, 196);
    },
  );
}
