import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/nanodoku/sharing.dart';

void main() {
  test('formatLevelShareText formats gained points and mm:ss', () {
    expect(
      formatLevelShareText(
        turkish: false,
        playerName: 'Player 1',
        stage: 'Island 2 · Level 8',
        seconds: 65,
        gained: 15,
        total: 120,
      ),
      'Player 1 · Island 2 · Level 8 · 01:05 · +15 pts (Total: 120)',
    );
  });

  test('formatLevelShareText handles replay +0 gained', () {
    expect(
      formatLevelShareText(
        turkish: true,
        playerName: 'Oyuncu 1',
        stage: 'Günlük 2026-12-25',
        seconds: 9,
        gained: 0,
        total: 42,
      ),
      'Oyuncu 1 · Günlük 2026-12-25 · 00:09 · Tekrar (Toplam: 42)',
    );
  });
}
