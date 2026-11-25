// Test helpers: real fonts (so screenshots show letters, not blocks) and a
// phone-sized view.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const phoneSizes = [Size(360, 640), Size(390, 844), Size(820, 1180)];

bool _fontsLoaded = false;

/// Loads Roboto as `Roboto` and `FlutterTest` (the family the test engine
/// falls back to, which also covers canvas text drawn without a family), and
/// the icon font as `MaterialIcons`. Safe to call repeatedly.
Future<void> loadRealFonts() async {
  if (_fontsLoaded) return;
  ByteData read(String f) =>
      ByteData.view(File('test/fonts/$f').readAsBytesSync().buffer);
  for (final fam in ['Roboto', 'FlutterTest']) {
    final l = FontLoader(fam);
    for (final f in [
      'Roboto-Regular.ttf',
      'Roboto-Bold.ttf',
      'Roboto-Black.ttf',
      'Roboto-Italic.ttf',
    ]) {
      l.addFont(Future.value(read(f)));
    }
    await l.load();
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(read('MaterialIcons-Regular.otf')));
  await icons.load();
  _fontsLoaded = true;
}

/// Makes the test view a phone of logical [size] at 2x with notch/home-bar
/// padding.
Future<void> setPhone(WidgetTester t, Size size) async {
  const ratio = 2.0;
  t.view.physicalSize = size * ratio;
  t.view.devicePixelRatio = ratio;
  t.view.padding = const FakeViewPadding(top: 47 * ratio, bottom: 34 * ratio);
  addTearDown(t.view.reset);
}
