import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'match_logic.dart';

/// Matching cards: tap a card on the left, then the one on the right that
/// goes with it. Check when every left card has a partner.
class MatchGame extends StoryPuzzleGame {
  MatchGame(this.config) : matcher = PairMatcher(config);

  final MatchConfig config;
  final PairMatcher matcher;
  String? selected;
  double _wrongFlash = 0;

  static const Rect check = Rect.fromLTWH(-90, 248, 180, 44);
  double get _top => config.prompt.isEmpty ? -280 : -240;

  Rect cardRect(bool left, int i) {
    final items = left ? config.left : config.right;
    final space = (240 - _top) / items.length;
    final h = min(130.0, space - 10);
    return Rect.fromLTWH(left ? -196 : 8, _top + i * space, 188, h);
  }

  @override
  void tapAt(Offset p) {
    for (var i = 0; i < config.left.length; i++) {
      if (cardRect(true, i).contains(p)) {
        final id = config.left[i].id;
        if (matcher.pairs.containsKey(id) && selected != id) {
          matcher.unpair(id);
        }
        selected = id;
        Sound.play(Sfx.select, volume: 0.5);
        return;
      }
    }
    for (var i = 0; i < config.right.length; i++) {
      if (cardRect(false, i).contains(p)) {
        final l = selected ?? (config.left.length == 1 ? config.left.first.id : null);
        if (l == null) return;
        matcher.pair(l, config.right[i].id);
        Sound.play(Sfx.place, volume: 0.6);
        // Move on to the next unmatched left card.
        selected = null;
        for (final x in config.left) {
          if (!matcher.pairs.containsKey(x.id)) {
            selected = x.id;
            break;
          }
        }
        return;
      }
    }
    if (check.contains(p) && matcher.complete) {
      if (matcher.submit()) {
        solved.value = true;
      } else {
        _wrongFlash = 0.6;
        Sound.play(Sfx.error, volume: 0.6);
        selected = config.left.firstWhere((x) => !matcher.pairs.containsKey(x.id)).id;
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_wrongFlash > 0) _wrongFlash = max(0, _wrongFlash - dt);
  }

  @override
  void paint(Canvas canvas) {
    if (config.prompt.isNotEmpty) drawTextIn(canvas, config.prompt, const Rect.fromLTWH(-196, -288, 392, 40), size: 14, color: const Color(0xFFB0A89A));
    // Lines between pairs.
    for (final e in matcher.pairs.entries) {
      final li = config.left.indexWhere((x) => x.id == e.key);
      final ri = config.right.indexWhere((x) => x.id == e.value);
      if (li < 0 || ri < 0) continue;
      final a = cardRect(true, li).centerRight;
      final b = cardRect(false, ri).centerLeft;
      canvas.drawLine(a, b, Paint()
        ..color = pBrass
        ..strokeWidth = 3);
    }
    for (var i = 0; i < config.left.length; i++) {
      final item = config.left[i];
      _card(canvas, cardRect(true, i), item, selected: selected == item.id || (config.left.length == 1), paired: matcher.pairs.containsKey(item.id));
    }
    final used = matcher.pairs.values.toSet();
    for (var i = 0; i < config.right.length; i++) {
      final item = config.right[i];
      _card(canvas, cardRect(false, i), item, paired: used.contains(item.id));
    }
    drawButton(canvas, check, _wrongFlash > 0 ? 'Not quite…' : 'Check', enabled: matcher.complete, fill: _wrongFlash > 0 ? const Color(0xFF5A1010) : const Color(0xFF8E1B1B));
  }

  void _card(Canvas canvas, Rect r, MatchItem item, {bool selected = false, bool paired = false}) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(12));
    canvas.drawRRect(rr, Paint()..color = selected ? const Color(0xFF3A2422) : pPanel);
    canvas.drawRRect(rr, Paint()
      ..color = selected ? pEmber : (paired ? pBrass : const Color(0x33FFFFFF))
      ..style = PaintingStyle.stroke
      ..strokeWidth = selected ? 2.5 : 1.5);
    final inner = r.deflate(10);
    canvas.save();
    canvas.clipRRect(rr);
    final h = drawTextIn(canvas, item.label, Rect.fromLTWH(inner.left, inner.top, inner.width, inner.height), size: 15, weight: FontWeight.w800, align: TextAlign.left);
    if (item.detail.isNotEmpty) {
      drawTextIn(canvas, item.detail, Rect.fromLTWH(inner.left, inner.top + h + 2, inner.width, inner.height - h), size: 12, color: const Color(0xFFB0A89A), align: TextAlign.left);
    }
    canvas.restore();
  }
}
