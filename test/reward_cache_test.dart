import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/services/reward_cache.dart';

void main() {
  group('RewardCache', () {
    late DateTime currentTime;
    late List<String> disposed;

    setUp(() {
      currentTime = DateTime(2026, 1, 1, 12, 0, 0);
      disposed = <String>[];
    });

    test(
      'deduplicates concurrent preload calls and consumes cached ad once',
      () async {
        var loadCalls = 0;
        final completer = Completer<String?>();
        final cache = RewardCache<String>(
          load: () {
            loadCalls++;
            return loadCalls == 1 ? completer.future : Future.value('ad-2');
          },
          dispose: disposed.add,
          now: () => currentTime,
        );

        final f1 = cache.preload();
        final f2 = cache.preload();
        expect(loadCalls, 1);

        completer.complete('ad-1');
        expect(await f1, isTrue);
        expect(await f2, isTrue);

        expect(await cache.take(), 'ad-1');
        expect(loadCalls, 1);
        expect(disposed, isEmpty);

        // Consumed once; next take triggers a fresh load.
        expect(await cache.take(), 'ad-2');
        expect(loadCalls, 2);
      },
    );

    test(
      'reloads after 55 minute expiration and disposes expired ad',
      () async {
        var loadCalls = 0;
        final cache = RewardCache<String>(
          load: () async {
            loadCalls++;
            return 'ad-$loadCalls';
          },
          dispose: disposed.add,
          now: () => currentTime,
        );

        expect(await cache.preload(), isTrue);
        expect(loadCalls, 1);

        // Advance 55 minutes -> expired.
        currentTime = currentTime.add(const Duration(minutes: 55));

        final ad = await cache.take();
        expect(ad, 'ad-2');
        expect(loadCalls, 2);
        expect(disposed, ['ad-1']);
      },
    );

    test(
      'failed null load returns false and allows subsequent retry',
      () async {
        var loadCalls = 0;
        final cache = RewardCache<String>(
          load: () async {
            loadCalls++;
            if (loadCalls == 1) return null;
            return 'ad-retry';
          },
          dispose: disposed.add,
          now: () => currentTime,
        );

        expect(await cache.preload(), isFalse);
        expect(loadCalls, 1);

        expect(await cache.preload(), isTrue);
        expect(loadCalls, 2);
        expect(await cache.take(), 'ad-retry');
      },
    );

    test(
      'clear during pending load invalidates it and disposes late ad',
      () async {
        final completer = Completer<String?>();
        final cache = RewardCache<String>(
          load: () => completer.future,
          dispose: disposed.add,
          now: () => currentTime,
        );

        final preloadFuture = cache.preload();
        cache.clear();

        completer.complete('late-ad');
        expect(await preloadFuture, isFalse);
        expect(disposed, ['late-ad']);
      },
    );
  });
}
