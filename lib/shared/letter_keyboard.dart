import 'dart:ui';

import 'canvas_text.dart';

/// Special keys on a [LetterKeyboard].
const String enterKey = '⏎';
const String backKey = '⌫';

/// The space bar, when a keyboard has one. Typing it means ' '.
const String spaceKey = ' ';

/// A QWERTY keyboard drawn on the canvas, for typing games.
///
/// With [actionKeys], the bottom row also gets Enter and Backspace. With
/// [spaceBar], a wide space bar sits under the letters.
class LetterKeyboard {
  const LetterKeyboard({required this.top, this.actionKeys = false, this.spaceBar = false});

  static const List<String> rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
  static const Size keySize = Size(36, 54);
  static const double gap = 4;
  static const double rowStep = 62;
  static const double wideKey = 54;
  static const Size spaceSize = Size(220, 44);

  /// Top edge of the first row, in world units.
  final double top;
  final bool actionKeys;
  final bool spaceBar;

  double get bottom => top + rowStep * 3 + (spaceBar ? spaceSize.height + 8 : 0);

  /// Every key on the keyboard.
  List<String> get keys => [
    for (final r in rows) ...r.split(''),
    if (actionKeys) ...[enterKey, backKey],
    if (spaceBar) spaceKey,
  ];

  /// The rectangle for [key], or null if it isn't on this keyboard.
  Rect? rectOf(String key) {
    final y = top + keySize.height / 2;
    if (spaceBar && key == spaceKey) {
      return Rect.fromCenter(center: Offset(0, top + 3 * rowStep + spaceSize.height / 2), width: spaceSize.width, height: spaceSize.height);
    }
    if (actionKeys && (key == enterKey || key == backKey)) {
      final half = (7 * (keySize.width + gap) - gap) / 2 + gap + wideKey / 2;
      final x = key == enterKey ? -half : half;
      return Rect.fromCenter(
        center: Offset(x, y + 2 * rowStep),
        width: wideKey,
        height: keySize.height,
      );
    }
    for (var r = 0; r < rows.length; r++) {
      final c = rows[r].indexOf(key);
      if (c < 0) continue;
      final n = rows[r].length;
      final x = (c - (n - 1) / 2) * (keySize.width + gap);
      return Rect.fromCenter(
        center: Offset(x, y + r * rowStep),
        width: keySize.width,
        height: keySize.height,
      );
    }
    return null;
  }

  /// The key under [p], allowing for the gaps between keys.
  String? hit(Offset p) {
    for (final k in keys) {
      if (rectOf(k)!.inflate(gap / 2 + 2).contains(p)) return k;
    }
    return null;
  }

  /// Draws every key. [fill] can pick a colour per key (null = [base]).
  void render(
    Canvas canvas, {
    Color base = const Color(0xFF3D3D5C),
    Color text = const Color(0xFFFFFFFF),
    Color? Function(String key)? fill,
  }) {
    for (final k in keys) {
      final r = RRect.fromRectAndRadius(rectOf(k)!, const Radius.circular(8));
      canvas.drawRRect(
        r.shift(const Offset(0, 3)),
        Paint()..color = const Color(0x66000000),
      );
      canvas.drawRRect(r, Paint()..color = fill?.call(k) ?? base);
      final label = k == spaceKey
          ? 'space'
          : (k != enterKey && k != backKey ? k.toUpperCase() : k);
      drawCenteredText(
        canvas,
        label,
        r.center,
        size: k == spaceKey ? 16 : (label != k ? 20 : 22),
        color: text,
      );
    }
  }
}
