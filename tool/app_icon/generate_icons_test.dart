// Draws the "Game Box" app icon and saves the PNGs that
// flutter_launcher_icons turns into every platform's icon sizes.
//
// Regenerate with:
//   flutter test tool/app_icon/generate_icons_test.dart
//   dart run flutter_launcher_icons
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

const navy = Color(0xFF14152B);
const tileColors = [Color(0xFF7C5CFF), Color(0xFF3FA34D), Color(0xFFFF8A3D), Color(0xFF2E86DE)];
const white = Color(0xFFFFFFFF);

/// The four tiles and their symbols, in the 512×512 design's units.
/// The tile grid spans 88–424 on both axes.
void drawTiles(Canvas canvas) {
  const origins = [Offset(88, 88), Offset(268, 88), Offset(88, 268), Offset(268, 268)];
  for (var i = 0; i < 4; i++) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(origins[i] & const Size(156, 156), const Radius.circular(40)),
      Paint()..color = tileColors[i],
    );
  }
  final fill = Paint()..color = white;

  // Planet with a ring.
  canvas.drawCircle(const Offset(166, 166), 28, fill);
  canvas.save();
  canvas.translate(166, 166);
  canvas.rotate(-22 * pi / 180);
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: 108, height: 34),
    Paint()
      ..color = white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10,
  );
  canvas.restore();

  // Leaf with a vein.
  canvas.drawPath(
    Path()
      ..moveTo(346, 120)
      ..cubicTo(392, 136, 396, 196, 346, 212)
      ..cubicTo(300, 196, 300, 136, 346, 120)
      ..close(),
    fill,
  );
  canvas.drawLine(
    const Offset(346, 132),
    const Offset(346, 204),
    Paint()
      ..color = tileColors[1]
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round,
  );

  // Gem.
  canvas.drawPath(
    Path()
      ..moveTo(166, 300)
      ..lineTo(208, 346)
      ..lineTo(166, 392)
      ..lineTo(124, 346)
      ..close(),
    fill,
  );

  // Rounded play triangle.
  final play = Path()
    ..moveTo(322, 304)
    ..lineTo(392, 346)
    ..lineTo(322, 388)
    ..close();
  canvas.drawPath(play, fill);
  canvas.drawPath(
    play,
    Paint()
      ..color = white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeJoin = StrokeJoin.round,
  );
}

Future<void> save(String name, void Function(Canvas canvas) draw) async {
  const size = 1024;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  draw(canvas);
  final image = await recorder.endRecording().toImage(size, size);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File('assets/icon/$name').writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('generate app icons', () async {
    Directory('assets/icon').createSync(recursive: true);

    // Full-bleed square: iOS and older Android round the corners themselves.
    await save('icon.png', (c) {
      c.drawRect(const Rect.fromLTWH(0, 0, 1024, 1024), Paint()..color = navy);
      c.scale(2);
      drawTiles(c);
    });

    // Android adaptive foreground: tiles only, shrunk into the safe zone so
    // circle and squircle masks never clip them. The navy comes from the
    // background colour set in pubspec.yaml.
    await save('icon_foreground.png', (c) {
      const span = 500.0;
      const k = span / 336;
      c.translate(512 - 256 * k, 512 - 256 * k);
      c.scale(k);
      drawTiles(c);
    });

    // Rounded square with a margin, for macOS, web and Windows, which show
    // the icon as drawn.
    await save('icon_rounded.png', (c) {
      const inner = 824.0;
      const k = inner / 512;
      c.translate((1024 - inner) / 2, (1024 - inner) / 2);
      c.scale(k);
      c.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 512, 512), const Radius.circular(112)),
        Paint()..color = navy,
      );
      drawTiles(c);
    });
  });
}
