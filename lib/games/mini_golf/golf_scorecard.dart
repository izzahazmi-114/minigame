import 'dart:math';

import 'package:flutter/material.dart';

import 'mini_golf_game.dart';

/// The end-of-round scorecard: strokes on each hole against par.
class GolfScorecard extends StatelessWidget {
  const GolfScorecard(this.card, {super.key});

  final List<HoleResult> card;

  static Color _colorFor(HoleResult h) {
    if (!h.sunk) return const Color(0xFFE5404F);
    final diff = h.strokes - h.par;
    if (diff < 0) return const Color(0xFF2E9E4F);
    if (diff == 0) return const Color(0xFF3A3A44);
    return const Color(0xFFE08A1E);
  }

  @override
  Widget build(BuildContext context) {
    final totalPar = card.fold(0, (sum, h) => sum + h.par);
    final totalStrokes = card.fold(0, (sum, h) => sum + h.strokes);
    const head = TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: Color(0xFF7A7A86));
    Widget cell(String text, {TextStyle? style, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: style ?? TextStyle(fontWeight: FontWeight.w700, color: color ?? const Color(0xFF3A3A44)),
      ),
    );

    Widget nine(int start) {
      final part = card.sublist(start, min(card.length, start + 9));
      return Table(
        columnWidths: const {0: FlexColumnWidth(1.4)},
        children: [
          TableRow(children: [cell('HOLE', style: head), for (var i = 0; i < part.length; i++) cell('${start + i + 1}', style: head)]),
          TableRow(children: [cell('PAR', style: head), for (final h in part) cell('${h.par}', color: const Color(0xFF7A7A86))]),
          TableRow(
            children: [
              cell('YOU', style: head),
              for (final h in part) cell(h.sunk ? '${h.strokes}' : '×', color: _colorFor(h)),
            ],
          ),
        ],
      );
    }

    final total = (par: totalPar, strokes: totalStrokes, sunk: true, points: 0);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFBF8EF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBFD7EA)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var start = 0; start < card.length; start += 9) ...[
            if (start > 0) const Divider(height: 10, color: Color(0xFFBFD7EA)),
            nine(start),
          ],
          if (card.isNotEmpty) ...[
            const Divider(height: 10, color: Color(0xFFBFD7EA)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('TOTAL  ', style: head),
                cell('$totalStrokes strokes · ${_overUnder(totalStrokes - totalPar)}', color: _colorFor(total)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _overUnder(int d) => d == 0 ? 'E' : (d > 0 ? '+$d' : '$d');
}
