import 'dart:ui';

/// Draws a small sprite described as rows of characters. Each character is
/// looked up in [palette]; anything not in it ('.') is transparent.
void drawPixels(Canvas canvas, List<String> rows, Map<String, Color> palette, Rect dest) {
  final px = dest.width / rows.first.length;
  final py = dest.height / rows.length;
  final paint = Paint()..isAntiAlias = false;
  for (var y = 0; y < rows.length; y++) {
    final row = rows[y];
    for (var x = 0; x < row.length; x++) {
      final color = palette[row[x]];
      if (color == null) continue;
      paint.color = color;
      // Slight overlap avoids hairline gaps between pixels when scaled.
      canvas.drawRect(Rect.fromLTWH(dest.left + x * px, dest.top + y * py, px + 0.5, py + 0.5), paint);
    }
  }
}

const List<String> heroSprite = [
  '..hhhh..',
  '.hhhhhh.',
  '.hvvvvh.',
  '.hhhhhh.',
  'waaaaaa.',
  'waaggaa.',
  'w.aa.aa.',
  '..bb.bb.',
];

const Map<String, Color> heroPalette = {
  'h': Color(0xFFB8C4D6),
  'v': Color(0xFF1E2233),
  'a': Color(0xFF3F6FD8),
  'g': Color(0xFFFFD447),
  'w': Color(0xFFE8EEF5),
  'b': Color(0xFF5A3B24),
};

const List<String> slimeSprite = [
  '........',
  '...gg...',
  '..gggg..',
  '.gwggwg.',
  '.gkggkg.',
  'gggggggg',
  'gLgggggg',
  '.gggggg.',
];

const Map<String, Color> slimePalette = {
  'g': Color(0xFF4CC75A),
  'L': Color(0xFF9BF0A3),
  'w': Color(0xFFFFFFFF),
  'k': Color(0xFF14301A),
};

const List<String> heartSprite = [
  '.rr.rr.',
  'rrrrrrr',
  'rrrrrrr',
  '.rrrrr.',
  '..rrr..',
  '...r...',
];

const Map<String, Color> heartPalette = {'r': Color(0xFFE5404F)};
const Map<String, Color> emptyHeartPalette = {'r': Color(0xFF4A3F55)};
