import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'jigsaw_logic.dart';

/// Scorched scraps of a letter: drag each one into place on the page.
class JigsawGame extends StoryPuzzleGame {
  JigsawGame(this.config) : jigsaw = Jigsaw(config);

  final JigsawConfig config;
  final Jigsaw jigsaw;

  /// The scrap being dragged and where it is.
  int? held;
  Offset heldAt = Offset.zero;

  static const double trayScale = 0.55;

  Offset pieceCenter(int i) {
    if (held == i) return heldAt;
    return jigsaw.slotOf[i] == i ? jigsaw.slotCenter(i) : jigsaw.trayPos(i);
  }

  Rect pieceRect(int i) {
    final s = jigsaw.pieceSize;
    final home = jigsaw.slotOf[i] == i || held == i;
    final k = home ? 1.0 : trayScale;
    return Rect.fromCenter(center: pieceCenter(i), width: s.width * k, height: s.height * k);
  }

  int? _pieceAt(Offset p) {
    for (var i = jigsaw.count - 1; i >= 0; i--) {
      if (jigsaw.slotOf[i] != i && pieceRect(i).contains(p)) return i;
    }
    return null;
  }

  @override
  void dragStart(Offset p) {
    held = _pieceAt(p);
    if (held != null) {
      heldAt = p;
      Sound.play(Sfx.paper, volume: 0.4);
    }
  }

  @override
  void dragMove(Offset p) {
    if (held != null) heldAt = p;
  }

  @override
  void dragEnd() {
    final h = held;
    if (h == null) return;
    held = null;
    if (jigsaw.drop(h, heldAt)) {
      Sound.play(Sfx.place, volume: 0.6);
      if (jigsaw.solved) solved.value = true;
    }
  }

  @override
  void paint(Canvas canvas) {
    // The empty page, with a faint outline of each scrap's place.
    canvas.drawRect(Jigsaw.board.inflate(6), Paint()..color = const Color(0xFF2A1E1A));
    for (var i = 0; i < jigsaw.count; i++) {
      canvas.drawRect(jigsaw.slotRect(i).deflate(1), Paint()
        ..color = const Color(0x22EDE4D3)
        ..style = PaintingStyle.stroke);
    }
    // Placed scraps first, then the tray, then the one being dragged.
    final order = [
      for (var i = 0; i < jigsaw.count; i++) if (jigsaw.slotOf[i] == i && held != i) i,
      for (var i = 0; i < jigsaw.count; i++) if (jigsaw.slotOf[i] != i && held != i) i,
      ?held,
    ];
    for (final i in order) {
      _piece(canvas, i);
    }
    drawTextIn(canvas, 'Drag the scraps onto the page', const Rect.fromLTWH(-196, 40, 392, 20), size: 13, color: const Color(0x99EDE4D3));
  }

  void _piece(Canvas canvas, int i) {
    final r = pieceRect(i);
    final slot = jigsaw.slotRect(i);
    canvas.save();
    canvas.clipRect(r);
    // Draw the whole page scaled so this scrap's part lands in [r].
    final k = r.width / slot.width;
    canvas.translate(r.left - slot.left * k, r.top - slot.top * k);
    canvas.scale(k);
    canvas.drawRect(Jigsaw.board, Paint()..color = const Color(0xFFE6D6B3));
    var y = Jigsaw.board.top + 18;
    for (final line in config.lines) {
      y += drawTextIn(canvas, line, Rect.fromLTWH(Jigsaw.board.left + 16, y, Jigsaw.board.width - 32, 200), size: 15, color: const Color(0xFF2A1E0E), align: TextAlign.left, style: FontStyle.italic) + 6;
    }
    canvas.restore();
    // Scorched edges.
    canvas.drawRect(r, Paint()
      ..color = const Color(0xAA3B1E0E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    if (held == i) {
      canvas.drawRect(r.inflate(2), Paint()
        ..color = pBrass
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
  }
}
