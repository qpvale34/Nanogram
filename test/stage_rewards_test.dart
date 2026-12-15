import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/free/blueprints.dart';
import 'package:reklam_getirisi_uygulamasi/free/free_store.dart';
import 'package:reklam_getirisi_uygulamasi/services/game_data_reset.dart';
import 'package:reklam_getirisi_uygulamasi/services/stage_rewards.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('unlocks stages 2..5 persistently and idempotently', () async {
    final rewards = StageRewards('Ada', hex: false);
    expect(await rewards.load(), isEmpty);

    await rewards.unlock(2);
    await rewards.unlock(2);
    await rewards.unlock(5);
    await rewards.unlock(1);
    await rewards.unlock(6);

    expect(await rewards.load(), equals({2, 5}));

    final reloaded = StageRewards('Ada', hex: false);
    expect(await reloaded.load(), equals({2, 5}));
  });

  test('isolates rewards by player and game mode', () async {
    final adaNano = StageRewards('Ada', hex: false);
    final adaHex = StageRewards('Ada', hex: true);
    final bobNano = StageRewards('Bob', hex: false);

    await adaNano.unlock(2);
    await adaHex.unlock(3);
    await bobNano.unlock(4);

    expect(await adaNano.load(), equals({2}));
    expect(await adaHex.load(), equals({3}));
    expect(await bobNano.load(), equals({4}));

    await adaNano.clear();
    expect(await adaNano.load(), isEmpty);
    expect(await adaHex.load(), equals({3}));
    expect(await bobNano.load(), equals({4}));
  });

  test(
    'GameDataReset.clear clears all players in the selected mode only',
    () async {
      final adaNano = StageRewards('Ada', hex: false);
      final bobNano = StageRewards('Bob', hex: false);
      final adaHex = StageRewards('Ada', hex: true);
      final bobHex = StageRewards('Bob', hex: true);

      await adaNano.unlock(2);
      await bobNano.unlock(3);
      await adaHex.unlock(4);
      await bobHex.unlock(5);

      await GameDataReset.clear(hex: true);

      expect(await adaHex.load(), isEmpty);
      expect(await bobHex.load(), isEmpty);
      expect(await adaNano.load(), equals({2}));
      expect(await bobNano.load(), equals({3}));

      await GameDataReset.clear(hex: false);

      expect(await adaNano.load(), isEmpty);
      expect(await bobNano.load(), isEmpty);
    },
  );

  test(
    'FreeStore.clear clears only player hex rewards; delete preserves them',
    () async {
      final model = blueprints[3];
      final store = FreeStore('Ada');
      final adaHex = StageRewards('Ada', hex: true);
      final adaNano = StageRewards('Ada', hex: false);
      final bobHex = StageRewards('Bob', hex: true);

      await adaHex.unlock(2);
      await adaNano.unlock(3);
      await bobHex.unlock(4);

      await store.delete(model);
      expect(await adaHex.load(), equals({2}));

      await store.clear([model]);
      expect(await adaHex.load(), isEmpty);
      expect(await adaNano.load(), equals({3}));
      expect(await bobHex.load(), equals({4}));
    },
  );
}
