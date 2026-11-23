import 'dart:math';
import 'dart:ui';

class JigsawConfig {
  const JigsawConfig({required this.rows, required this.cols, required this.lines, this.seed = 7});
  final int rows;
  final int cols;

  /// The letter's text, drawn across the pieces.
  final List<String> lines;
  final int seed;
}

/// A torn page. Drag each scrap to its place; it snaps in when close.
class Jigsaw {
  Jigsaw(this.config) : slotOf = List.filled(config.rows * config.cols, -1) {
    final rng = Random(config.seed);
    final spots = [for (var i = 0; i < count; i++) i]..shuffle(rng);
    for (var i = 0; i < count; i++) {
      _tray[i] = spots[i];
    }
  }

  final JigsawConfig config;

  /// Which slot each piece sits in; -1 while still in the tray.
  final List<int> slotOf;
  final Map<int, int> _tray = {};

  /// The page: top half of the 420×600 puzzle world.
  static const Rect board = Rect.fromLTRB(-180, -285, 180, 15);
  static const double snapDistance = 30;

  int get count => config.rows * config.cols;
  Size get pieceSize => Size(board.width / config.cols, board.height / config.rows);

  Rect slotRect(int i) {
    final s = pieceSize;
    return Rect.fromLTWH(board.left + (i % config.cols) * s.width, board.top + (i ~/ config.cols) * s.height, s.width, s.height);
  }

  Offset slotCenter(int i) => slotRect(i).center;

  /// Where piece [i] waits in the tray below the page.
  Offset trayPos(int i) {
    final spot = _tray[i]!;
    final perRow = max(1, min(count, 5));
    final row = spot ~/ perRow;
    final col = spot % perRow;
    return Offset(-160 + col * 80 + (row.isOdd ? 30 : 0), 90 + row * 70.0);
  }

  void place(int piece, int slot) => slotOf[piece] = slot;

  /// Drops [piece] at [at]: it snaps home if close enough, else goes back
  /// to the tray. Returns whether it snapped.
  bool drop(int piece, Offset at) {
    if ((at - slotCenter(piece)).distance <= snapDistance) {
      place(piece, piece);
      return true;
    }
    slotOf[piece] = -1;
    return false;
  }

  bool get solved {
    for (var i = 0; i < count; i++) {
      if (slotOf[i] != i) return false;
    }
    return true;
  }
}
