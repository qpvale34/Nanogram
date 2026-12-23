import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reklam_getirisi_uygulamasi/nanodoku/campaign.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/league.dart';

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

  test('clearScore resets active points across re-open while preserving campaign and other players', () async {
    SharedPreferences.setMockInitialValues({
      'nanodoku_v1:Alice': ['6'],
      'last_player': 'Alice',
    });
    final prefs = await SharedPreferences.getInstance();
    var league = League(Campaign(prefs));

    expect(league.record(level: 1, stars: 3), 200);
    expect(league.record(level: 6, stars: 2), 200);
    expect(league.record(level: 20261223, stars: 3, daily: 20261223), 150);
    final unlockedBefore = league.save.unlocked;
    final totalStarsBefore = league.save.totalStars;

    expect(league.add('Bob'), isTrue);
    league = League(Campaign(prefs));
    expect(league.record(level: 1, stars: 2), 200);

    league.select('Alice');
    league = League(Campaign(prefs));
    expect(league.points, greaterThan(0));

    league.clearScore();
    expect(league.points, 0);
    expect(league.save.stars(1), 3);
    expect(league.save.stars(6), 2);
    expect(league.save.unlocked, unlockedBefore);
    expect(league.save.totalStars, totalStarsBefore);
    expect(league.scores['Bob'], 200);

    // Persists across re-open.
    league = League(Campaign(prefs));
    expect(league.points, 0);
    expect(league.save.stars(1), 3);
    expect(league.save.stars(6), 2);
    expect(league.save.unlocked, unlockedBefore);
    expect(league.scores['Bob'], 200);
  });

  test('clearScore blocks re-crediting prior daily, credits next daily, and starts replay points fresh', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final league = League(Campaign(prefs));

    expect(league.record(level: 1, stars: 3), 300);
    expect(league.record(level: 20261223, stars: 3, daily: 20261223), 150);
    expect(league.points, 450);

    league.clearScore();
    expect(league.points, 0);
    expect(league.save.stars(1), 3);

    // Previously won daily cannot be credited again.
    expect(league.record(level: 20261223, stars: 3, daily: 20261223), 0);
    expect(league.points, 0);

    // Distinct next daily gives 150.
    expect(league.record(level: 20261224, stars: 2, daily: 20261224), 150);
    expect(league.points, 150);

    // Replay starts fresh for points even though lifetime stars is 3.
    expect(league.record(level: 1, stars: 2), 200);
    expect(league.points, 350);
    expect(league.record(level: 1, stars: 2), 0);
    expect(league.record(level: 1, stars: 3), 100);
    expect(league.points, 450);
    expect(league.record(level: 1, stars: 3), 0);
    expect(league.points, 450);
  });

  test(
    'repeated clearScore calls are idempotent and reset fresh points',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var league = League(Campaign(prefs));

      expect(league.record(level: 1, stars: 2), 200);
      league.clearScore();
      league.clearScore();
      expect(league.points, 0);

      expect(league.record(level: 2, stars: 1), 100);
      expect(league.points, 100);

      league.clearScore();
      expect(league.points, 0);

      league = League(Campaign(prefs));
      expect(league.points, 0);
    },
  );
}
