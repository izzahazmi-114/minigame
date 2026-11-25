import 'dart:math';

import 'package:flutter/material.dart';

import '../engine/case_data.dart';
import 'story_theme.dart';

const double _gap = 8;
const double _chipHeight = 44;

/// The door labels of a room, in one bar docked at the bottom of the screen.
/// Open exits come first, then locked ones. Up to three rows; beyond that the
/// bar scrolls sideways in a single row.
class ExitChips extends StatelessWidget {
  const ExitChips({
    super.key,
    required this.room,
    required this.openRooms,
    required this.accent,
    required this.onTap,
  });

  final Room room;
  final Set<String> openRooms;
  final Color accent;
  final void Function(RoomExit) onTap;

  static const _style = TextStyle(
    color: StoryColors.bone,
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );
  static const _padH = 16.0;

  double _width(RoomExit x, bool locked, TextStyle style, TextScaler scaler) {
    final tp = TextPainter(
      text: TextSpan(text: x.label, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final w = tp.width;
    tp.dispose();
    return w + 2 * _padH + 2 + (locked ? 22 : 0);
  }

  Widget _chip(RoomExit x, bool locked, double maxW) {
    return Opacity(
      opacity: locked ? 0.5 : 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW, minHeight: _chipHeight),
        child: Material(
          key: Key('exit_${x.toRoom}'),
          color: const Color(0xCC120A0C),
          shape: StadiumBorder(side: BorderSide(color: accent)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => onTap(x),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _padH),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (locked) ...[
                    const Icon(Icons.lock, size: 16, color: StoryColors.bone),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      x.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _style,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final exits = [
      ...room.exits.where((x) => openRooms.contains(x.toRoom)),
      ...room.exits.where((x) => !openRooms.contains(x.toRoom)),
    ];
    if (exits.isEmpty) return const SizedBox.shrink();
    final style = DefaultTextStyle.of(context).style.merge(_style);
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        final avail = c.maxWidth - 2 * _gap;
        final locked = [for (final x in exits) !openRooms.contains(x.toRoom)];
        final widths = [
          for (var i = 0; i < exits.length; i++)
            min(_width(exits[i], locked[i], style, scaler), avail),
        ];
        // Count the rows a wrap would need.
        var rows = 1;
        var x = 0.0;
        for (final w in widths) {
          if (x > 0 && x + _gap + w > avail) {
            rows++;
            x = w;
          } else {
            x += (x > 0 ? _gap : 0) + w;
          }
        }
        final Widget bar;
        if (rows <= 3) {
          bar = Wrap(
            alignment: WrapAlignment.center,
            spacing: _gap,
            runSpacing: _gap,
            children: [
              for (var i = 0; i < exits.length; i++)
                _chip(exits[i], locked[i], avail),
            ],
          );
        } else {
          final total =
              widths.fold<double>(0, (a, w) => a + w) + _gap * (exits.length - 1);
          final w = min(total, avail);
          final fade = min(24.0, w) / w;
          bar = Center(
            child: SizedBox(
              width: w,
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (r) => LinearGradient(
                  colors: const [Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
                  stops: [0, 1 - fade, 1],
                ).createShader(r),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < exits.length; i++) ...[
                        if (i > 0) const SizedBox(width: _gap),
                        _chip(exits[i], locked[i], avail),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        return Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0x99000000)],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(_gap, 16, _gap, _gap),
              child: SizedBox(width: double.infinity, child: bar),
            ),
          ],
        );
      },
    );
  }
}
