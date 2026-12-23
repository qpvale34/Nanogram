import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Every Island.index 0..5 has distinct OGG voice and place assets and MainActivity registrations', () {
    final mainActivity = File(
      'android/app/src/main/kotlin/com/nanogram3d/app/MainActivity.kt',
    ).readAsStringSync();

    final voiceHashes = <String>{};
    final placeHashes = <String>{};

    for (var i = 0; i <= 5; i++) {
      for (final prefix in ['nano_voice', 'nano_place']) {
        final name = '${prefix}_$i';
        final file = File('android/app/src/main/res/raw/$name.ogg');
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Missing raw OGG asset: ${file.path}',
        );

        final bytes = file.readAsBytesSync();
        expect(
          bytes.length,
          greaterThan(4),
          reason: 'Empty OGG asset: ${file.path}',
        );
        expect(
          String.fromCharCodes(bytes.sublist(0, 4)),
          'OggS',
          reason: 'Invalid OggS header in ${file.path}',
        );

        final signature = '${bytes.length}:${bytes.join(',')}';
        if (prefix == 'nano_voice') {
          expect(
            voiceHashes.add(signature),
            isTrue,
            reason: 'Duplicate nano_voice OGG asset at index $i',
          );
        } else {
          expect(
            placeHashes.add(signature),
            isTrue,
            reason: 'Duplicate nano_place OGG asset at index $i',
          );
        }

        expect(
          mainActivity.contains('"$name" to R.raw.$name'),
          isTrue,
          reason: 'Missing MainActivity.kt registration for $name',
        );
      }
    }
  });
}
