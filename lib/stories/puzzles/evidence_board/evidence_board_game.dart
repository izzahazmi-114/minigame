import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'evidence_board_logic.dart';

/// A corkboard: drag red string from a clue card to the person or company
/// it points to. Tap a clue to take its string down. Check when done.
class EvidenceBoardGame extends StoryPuzzleGame {
  EvidenceBoardGame(this.config) : board = EvidenceBoard(config);

  final EvidenceBoardConfig config;
  final EvidenceBoard board;
  int? _held;
  Offset? _finger;
  double _wrongFlash = 0;

  final Rect checkButton = const Rect.fromLTWH(-130, 252, 260, 40);

  double _rowH(int n) => min(62.0, 520 / n);
  Rect clueRect(int i) => Rect.fromLTWH(-196, -282 + i * _rowH(config.clues.length), 176, _rowH(config.clues.length) - 8);
  Rect targetRect(int i) => Rect.fromLTWH(56, -282 + i * _rowH(config.targets.length), 140, _rowH(config.targets.length) - 8);

  int? _clueAt(Offset p) {
    for (var i = 0; i < config.clues.length; i++) {
      if (clueRect(i).contains(p)) return i;
    }
    return null;
  }

  int? _targetAt(Offset p) {
    for (var i = 0; i < config.targets.length; i++) {
      if (targetRect(i).inflate(6).contains(p)) return i;
    }
    return null;
  }

  @override
  void tapAt(Offset p) {
    if (checkButton.contains(p)) {
      if (board.links.length < config.clues.length) return;
      if (board.submit()) {
        Sound.play(Sfx.success);
        solved.value = true;
      } else {
        Sound.play(Sfx.error, volume: 0.5);
        _wrongFlash = 0.7;
      }
      return;
    }
    final c = _clueAt(p);
    if (c != null && board.links.containsKey(config.clues[c].id)) {
      board.unlink(config.clues[c].id);
      Sound.play(Sfx.click, volume: 0.4);
    }
  }

  @override
  void dragStart(Offset p) {
    _held = _clueAt(p);
    _finger = p;
  }

  @override
  void dragMove(Offset p) => _finger = p;

  @override
  void dragEnd() {
    final h = _held;
    final f = _finger;
    _held = null;
    _finger = null;
    if (h == null || f == null) return;
    final t = _targetAt(f);
    if (t == null) return;
    board.link(config.clues[h].id, config.targets[t].id);
    Sound.play(Sfx.place, volume: 0.5);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_wrongFlash > 0) _wrongFlash = max(0, _wrongFlash - dt);
  }

  @override
  void paint(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTRB(-210, -300, 210, 300), Paint()..color = const Color(0xFF8A6A45));
    final string = Paint()
      ..color = const Color(0xFFD32F2F)
      ..strokeWidth = 2.5;
    for (final e in board.links.entries) {
      final c = config.clues.indexWhere((x) => x.id == e.key);
      final t = config.targets.indexWhere((x) => x.id == e.value);
      if (c >= 0 && t >= 0) canvas.drawLine(clueRect(c).centerRight, targetRect(t).centerLeft, string);
    }
    final h = _held;
    final f = _finger;
    if (h != null && f != null) canvas.drawLine(clueRect(h).centerRight, f, string..color = const Color(0xAAD32F2F));
    for (var i = 0; i < config.clues.length; i++) {
      _card(canvas, clueRect(i), config.clues[i], const Color(0xFFF3EBD8), board.links.containsKey(config.clues[i].id));
    }
    for (var i = 0; i < config.targets.length; i++) {
      _card(canvas, targetRect(i), config.targets[i], const Color(0xFFDCE6F2), false);
    }
    drawButton(
      canvas,
      checkButton,
      _wrongFlash > 0 ? 'Some strings were wrong' : 'Check the board',
      enabled: board.links.length >= config.clues.length,
      fill: _wrongFlash > 0 ? const Color(0xFF5A1010) : const Color(0xFF8E1B1B),
    );
  }

  void _card(Canvas canvas, Rect r, BoardCard card, Color paper, bool pinned) {
    canvas.drawRect(r.shift(const Offset(2, 3)), Paint()..color = const Color(0x55000000));
    canvas.drawRect(r, Paint()..color = paper);
    canvas.drawCircle(Offset(r.center.dx, r.top + 4), 5, Paint()..color = pinned ? const Color(0xFFD32F2F) : const Color(0xFF555555));
    canvas.save();
    canvas.clipRect(r);
    drawTextIn(canvas, card.label, Rect.fromLTWH(r.left + 8, r.top + 10, r.width - 16, r.height - 12), size: 13, color: const Color(0xFF2A1E0E), weight: FontWeight.w800, align: TextAlign.left);
    canvas.restore();
  }
}
