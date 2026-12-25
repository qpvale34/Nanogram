import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:reklam_getirisi_uygulamasi/edition.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/hex_relics.dart';
import 'package:reklam_getirisi_uygulamasi/widgets/nano_jewels.dart';

Future<void> draw(String path, int size, {int count = 1}) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)..scale(size / 100);
  for (var i = 0; i < count; i++) {
    canvas.save();
    canvas.translate(i * 100.0, 0);
    const tile = Rect.fromLTWH(0, 0, 100, 100);
    canvas.clipRect(tile);
    canvas.drawRect(
      tile,
      Paint()
        ..shader = Gradient.radial(
          const Offset(50, 43),
          69,
          isHexApp
              ? const [Color(0xff207f82), Color(0xff082237), Color(0xff030a16)]
              : const [Color(0xff9c3450), Color(0xff381132), Color(0xff0b0c23)],
          const [0, .70, 1],
        ),
    );
    if (count == 1) {
      canvas.translate(50, 50);
      canvas.scale(.81);
      canvas.translate(-50, -50);
    }
    if (isHexApp) {
      paintHexRelic(canvas, i);
    } else {
      paintNanoJewel(canvas, i);
    }
    canvas.restore();
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(size * count, size);
  picture.dispose();
  final bytes = (await image.toByteData(format: ImageByteFormat.png))!;
  image.dispose();
  await File(path).writeAsBytes(
    bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Render $appTitle launcher and collector sheet', () async {
    for (final entry in const {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    }.entries) {
      await draw(
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
        entry.value,
      );
    }
    await draw('docs/play/icon.png', 512);
    await draw('docs/play/collection.png', 320, count: 4);
    const dir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final spec = jsonDecode(await File('$dir/Contents.json').readAsString());
    for (final item in spec['images']) {
      if (item['filename'] == null) continue;
      final points = double.parse(item['size'].split('x').first);
      final scale = int.parse(item['scale'].split('x').first);
      await draw('$dir/${item["filename"]}', (points * scale).round());
    }
  });
}
