import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/league.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/premium_access.dart';

void main() {
  test(
    'naming a returning guest retains progress and protects the name',
    () async {
      SharedPreferences.setMockInitialValues({
        'nanodoku_v1:': <String>['7'],
      });
      final prefs = await SharedPreferences.getInstance();
      final league = League(Campaign(prefs));
      expect(league.add('  ', nameGuest: true), isFalse);
      expect(league.add(' Deniz ', nameGuest: true), isTrue);
      expect(Campaign(prefs).displayName, 'Deniz');
      expect(Campaign(prefs).current, 7);
      expect(league.add('deniz'), isFalse);
      expect(league.add('Mavi'), isTrue);
      expect(Campaign(prefs).current, 1);
      League(Campaign(prefs)).select('');
      expect(Campaign(prefs).displayName, 'Deniz');
      expect(Campaign(prefs).current, 7);
    },
  );
  test('legacy completed levels count toward points', () async {
    SharedPreferences.setMockInitialValues({
      'nanodoku_v1:': ['4'],
    });
    final prefs = await SharedPreferences.getInstance();
    final league = League(Campaign(prefs));

    expect(league.points, 300);
  });

  test(
    'record credits improvements, endless levels, and avoids duplicates',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final league = League(Campaign(prefs));

      expect(league.record(level: 1, stars: 2), 200);
      expect(league.points, 200);

      expect(league.record(level: 1, stars: 2), 0);
      expect(league.record(level: 1, stars: 1), 0);
      expect(league.points, 200);

      expect(league.record(level: 1, stars: 3), 100);
      expect(league.points, 300);

      expect(league.record(level: 60, stars: 2), 200);
      expect(league.points, 500);
    },
  );

  test('daily wins award 150 points once per distinct day', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final league = League(Campaign(prefs));

    expect(league.record(level: 20261223, stars: 3, daily: 20261223), 150);
    expect(league.points, 150);
    expect(league.save.dailyWon(20261223), isTrue);

    expect(league.record(level: 20261223, stars: 3, daily: 20261223), 0);
    expect(league.points, 150);

    expect(league.record(level: 20261224, stars: 1, daily: 20261224), 150);
    expect(league.points, 300);
  });

  test(
    'profiles are independent, validated, sorted, and competition-ranked',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var league = League(Campaign(prefs));

      expect(league.players, ['']);
      expect(league.add(''), isFalse);
      expect(league.add('   '), isFalse);

      expect(league.add('Alice'), isTrue);
      expect(prefs.getString('last_player'), 'Alice');
      expect(league.add('alice'), isFalse);

      league = League(Campaign(prefs));
      expect(league.record(level: 1, stars: 2), 200);

      expect(league.add('Bob'), isTrue);
      league = League(Campaign(prefs));
      expect(league.record(level: 1, stars: 2), 200);

      expect(league.add('Cara'), isTrue);
      league = League(Campaign(prefs));
      expect(league.record(level: 1, stars: 1), 100);

      league.select('');
      expect(prefs.getString('last_player'), '');
      league = League(Campaign(prefs));
      expect(league.points, 0);

      final players = league.players;
      expect(players.length, 4);
      expect(players.sublist(0, 2), unorderedEquals(['Alice', 'Bob']));
      expect(players[2], 'Cara');
      expect(players[3], '');

      expect(league.rank('Alice'), 1);
      expect(league.rank('Bob'), 1);
      expect(league.rank('Cara'), 3);
      expect(league.rank(''), 4);
    },
  );

  for (final id in ['Ali', '']) {
    test(
      'delete active "$id" only, keeping Alice and Play ownership',
      () async {
        final key = 'nanodoku_v1:$id';
        final data = <String, Object>{
          key: <String>['1', 'm2'],
          'nanodoku_daily:$key': <String>['1'],
          'won:nanodoku_daily:$key': 20261224,
          'nanodoku_stars:$key:1': 3,
          Campaign.aliasKey(id): 'Mavi',
          'nanodoku_league:days:$key': <String>['20261224'],
          'nanodoku_league:round:$key': '{"1":3}',
          'nanodoku_league:showName:$key': false,
          'nanodoku_records:$key:best:1': 7,
          'nanodoku_journal:earrings:$key': 3,
          'nanodoku_premium:$key:simulated': <String>['nano_mask_1'],
        };
        SharedPreferences.setMockInitialValues({
          ...data,
          'last_player': id,
          'nanodoku_league:players': <String>[id, 'Alice'],
          'nanodoku_v1:Alice': <String>['1'],
          'nanodoku_stars:nanodoku_v1:Alice:1': 2,
          'nanodoku_premium:nanodoku_v1:Alice:simulated': <String>[
            'nano_skin_2',
          ],
          PremiumAccess.playKey: <String>['nano_earring_3'],
        });
        final prefs = await SharedPreferences.getInstance();
        final league = League(Campaign(prefs));
        expect(league.points, 450);
        await league.deletePlayer();
        expect(prefs.getKeys().intersection(data.keys.toSet()), isEmpty);
        final after = League(Campaign(prefs));
        expect(after.players, ['Alice']);
        expect(after.save.player, 'Alice');
        expect(after.points, 200);
        expect(PremiumAccess(after.save).has('nano_skin_2'), isTrue);
        expect(prefs.getStringList(PremiumAccess.playKey), ['nano_earring_3']);
      },
    );
  }

  test('deleting last profile returns to unnamed start', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final league = League(Campaign(prefs));
    league.add('Mavi', nameGuest: true);
    league.record(level: 1, stars: 2);
    await league.deletePlayer();
    final after = League(Campaign(prefs));
    expect(after.save.displayName, isEmpty);
    expect(after.points, 0);
    expect(after.save.unlocked, 1);
    expect(prefs.containsKey('nanodoku_league:players'), isFalse);
  });
}
