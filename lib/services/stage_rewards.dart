import 'package:shared_preferences/shared_preferences.dart';

class StageRewards {
  StageRewards(this.player, {required this.hex});

  static const List<int> stages = [2, 3, 4, 5];

  final String player;
  final bool hex;

  static String prefixFor({required bool hex}) =>
      'stage_reward_v1:${hex ? 'hex' : 'nano'}:';

  String _key(int stage) =>
      '${prefixFor(hex: hex)}${Uri.encodeComponent(player)}:$stage';

  Future<Set<int>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final unlocked = <int>{};
    for (final stage in stages) {
      if (prefs.getBool(_key(stage)) == true) {
        unlocked.add(stage);
      }
    }
    return unlocked;
  }

  Future<void> unlock(int stage) async {
    if (stage < 2 || stage > 5) return;
    final prefs = await SharedPreferences.getInstance();
    final key = _key(stage);
    if (prefs.getBool(key) == true) return;
    if (!await prefs.setBool(key, true)) {
      throw StateError('Aşama reklam kaydı yazılamadı.');
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final stage in stages) {
      if (!await prefs.remove(_key(stage))) {
        throw StateError('Aşama reklam kaydı silinemedi.');
      }
    }
  }
}
