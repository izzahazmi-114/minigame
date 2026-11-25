import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../../engine/case_data.dart';
import '../../scene/room_game.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'sound_search_logic.dart';

/// Follow the sound in the dark. The laugh gets louder (and the ring
/// brighter) as the torch gets closer; tap where it's coming from.
class SoundSearchGame extends StoryPuzzleGame {
  SoundSearchGame(this.config) : search = SoundSearch(config);

  final SoundSearchConfig config;
  final SoundSearch search;
  Offset torch = const Offset(0, 120);
  double _sinceSound = 2;
  String? _note;

  static const double every = 2.5;

  /// The glints only show right under the beam here: the sound is the clue.
  static const double glintReach = 1.0;

  Room get sceneRoom => Room(id: 'search', name: '', art: config.roomArt, darkness: 0.9);

  @override
  void tapAt(Offset p) {
    if ((p - torch).distance > RoomGame.reach) {
      torch = p;
      return;
    }
    if (search.tryFind(p)) {
      Sound.play(Sfx.lock);
      solved.value = true;
    } else {
      torch = p;
      _note = search.loudness(p) > 0.75 ? 'Very close…' : 'Nothing here. Listen.';
    }
  }

  @override
  void dragMove(Offset p) => torch = p;

  @override
  void update(double dt) {
    super.update(dt);
    if (solved.value) return;
    _sinceSound += dt;
    if (_sinceSound >= every) {
      _sinceSound = 0;
      Sound.play(config.sound, volume: search.loudness(torch));
    }
  }

  @override
  void paint(Canvas canvas) {
    final view = camera.visibleWorldRect;
    paintRoomScene(canvas, sceneRoom, view, torch: torch, time: time, inspected: const {}, showExits: false, glintReach: glintReach);
    // A ring around the torch that pulses brighter the closer you are, so
    // the search works with the sound off too.
    final loud = search.loudness(torch);
    final pulse = (_sinceSound / every);
    canvas.drawCircle(torch, RoomGame.beamRadius * (0.6 + 0.5 * pulse), Paint()
      ..color = Color.fromRGBO(224, 90, 71, max(0, loud * (1 - pulse)))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 + 4 * loud);
    if (search.found) {
      // The thing in the branches, caught in the beam.
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: config.target, width: 46, height: 28), const Radius.circular(4)), Paint()..color = const Color(0xFF3E3E3E));
      canvas.drawCircle(config.target.translate(-10, 0), 6, Paint()..color = const Color(0xFF9E9E9E));
      canvas.drawCircle(config.target.translate(10, 0), 6, Paint()..color = const Color(0xFF9E9E9E));
    }
    final bar = Rect.fromLTWH(view.left + 30, view.bottom - 40, view.width - 60, 10);
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(5)), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * loud, bar.height), const Radius.circular(5)), Paint()..color = pEmber);
    drawTextIn(canvas, _note ?? 'How loud the laugh is', Rect.fromLTWH(view.left, view.bottom - 66, view.width, 20), size: 13, color: const Color(0xCCEDE4D3));
  }
}
