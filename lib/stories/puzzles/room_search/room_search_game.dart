import 'dart:ui';

import 'package:flame/components.dart';

import '../../../services/sound.dart';
import '../../engine/case_data.dart';
import '../../scene/room_game.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';

class RoomSearchConfig {
  const RoomSearchConfig({required this.roomId, required this.targets});
  final String roomId;

  /// Hotspot ids that must all be found.
  final Set<String> targets;
}

/// Search a room by torchlight for the things that don't fit. Every target
/// found is marked; when all are found, it's solved.
class RoomSearchGame extends StoryPuzzleGame {
  RoomSearchGame(this.room, this.targets, {this.hotspotShown});

  /// Whether a hotspot exists on the current story path (null: all do).
  final bool Function(Hotspot)? hotspotShown;

  final Room room;
  final Set<String> targets;
  final Set<String> found = {};
  final Set<String> looked = {};
  Offset torch = const Offset(0, 40);

  /// What the last thing looked at was.
  String? message;
  bool messageIsClue = false;

  @override
  Vector2 get worldSize => RoomGame.viewSize;

  @override
  void tapAt(Offset p) {
    final tap = p;
    final far = (tap - torch).distance > RoomGame.reach;
    if (far && room.searchTool != SearchTool.torch) {
      torch = tap;
      return;
    }
    final spot = lensToRoom(room, torch, tap);
    for (final h in room.hotspots) {
      if (hotspotShown?.call(h) == false) continue;
      if (!h.area.inflate(8).contains(spot)) continue;
      if (far && !glintVisible(h.area.center, torch, RoomGame.beamRadius, 1.3)) continue;
      looked.add(h.id);
      message = h.text;
      messageIsClue = targets.contains(h.id);
      if (messageIsClue && found.add(h.id)) {
        Sound.play(Sfx.star, volume: 0.6);
        if (found.length == targets.length) solved.value = true;
      } else {
        Sound.play(Sfx.tap, volume: 0.4);
      }
      return;
    }
    torch = tap;
  }

  @override
  void dragMove(Offset p) => torch = p;

  /// Where the text about the last thing looked at is shown: on the other
  /// half of the screen from the lens, so it never hides what you're
  /// looking at.
  Rect messageRect(Rect view) => torch.dy > view.center.dy
      ? Rect.fromLTRB(view.left + 14, view.top + 84, view.right - 14, view.top + 204)
      : Rect.fromLTRB(view.left + 14, view.bottom - 140, view.right - 14, view.bottom - 20);

  @override
  void paint(Canvas canvas) {
    final view = camera.visibleWorldRect;
    paintRoomScene(canvas, room, view, torch: torch, time: time, inspected: found, targets: targets, showExits: false, hotspotShown: hotspotShown);
    final m = message;
    if (m != null) {
      final box = messageRect(view);
      canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(14)), Paint()..color = const Color(0xEE120A0C));
      drawTextIn(canvas, (messageIsClue ? '✓ ' : '') + m, box.deflate(14), size: 15, align: TextAlign.left, color: messageIsClue ? pBone : const Color(0xFFB0A89A));
    }
  }
}
