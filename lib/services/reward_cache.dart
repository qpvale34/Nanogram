/// Single-use inventory. Google rewarded ads expire after one hour.
class RewardCache<T extends Object> {
  RewardCache({required this.load, required this.dispose, required this.now});

  final Future<T?> Function() load;
  final void Function(T) dispose;
  final DateTime Function() now;
  Future<bool>? _pending;
  int _generation = 0;
  T? _ad;
  DateTime? _received;

  Future<bool> preload() {
    final ad = _ad;
    if (ad != null) {
      final age = now().difference(_received!);
      if (!age.isNegative && age < const Duration(minutes: 55)) {
        return Future.value(true);
      }
      clear();
    }
    return _pending ??= _fetch(_generation);
  }

  Future<bool> _fetch(int generation) async {
    try {
      final ad = await Future.sync(load);
      if (ad == null) return false;
      if (generation != _generation) {
        dispose(ad);
        return false;
      }
      _ad = ad;
      _received = now();
      return true;
    } catch (_) {
      return false;
    } finally {
      if (generation == _generation) _pending = null;
    }
  }

  Future<T?> take() async {
    final loading = preload();
    final requested = _generation;
    if (!await loading || requested != _generation) return null;
    final ad = _ad;
    _ad = null;
    return ad;
  }

  void clear() {
    _generation++;
    _pending = null;
    final ad = _ad;
    _ad = null;
    if (ad != null) dispose(ad);
  }
}
