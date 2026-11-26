import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../engine/case_data.dart';
import '../engine/story_runner.dart';
import 'call_tagger/call_tagger_game.dart';
import 'call_tagger/call_tagger_logic.dart';
import 'cipher/cipher_game.dart';
import 'cipher/cipher_logic.dart';
import 'code_lock/code_lock_game.dart';
import 'code_lock/code_lock_logic.dart';
import 'evidence_board/evidence_board_game.dart';
import 'evidence_board/evidence_board_logic.dart';
import 'fingerprint/fingerprint_game.dart';
import 'fingerprint/fingerprint_logic.dart';
import 'hide/hide_game.dart';
import 'hide/hide_logic.dart';
import 'jigsaw/jigsaw_game.dart';
import 'jigsaw/jigsaw_logic.dart';
import 'logic_grid/logic_grid_game.dart';
import 'logic_grid/logic_grid_logic.dart';
import 'log_reader/log_reader_game.dart';
import 'log_reader/log_reader_logic.dart';
import 'match/match_game.dart';
import 'match/match_logic.dart';
import 'phone_unlock/phone_unlock_game.dart';
import 'phone_unlock/phone_unlock_logic.dart';
import 'present/present_game.dart';
import 'present/present_logic.dart';
import 'room_search/room_search_game.dart';
import 'sound_search/sound_search_game.dart';
import 'sound_search/sound_search_logic.dart';
import 'spot_diff/spot_diff_game.dart';
import 'spot_diff/spot_diff_logic.dart';
import 'switches/switches_game.dart';
import 'switches/switches_logic.dart';
import 'timetable/timetable_game.dart';
import 'timetable/timetable_logic.dart';

/// A puzzle drawn with Flame. Set [solved] to true when it's done; the
/// puzzle screen does the rest.
abstract class StoryPuzzleGame extends FlameGame with TapCallbacks, DragCallbacks {
  final ValueNotifier<bool> solved = ValueNotifier(false);

  /// The world the puzzle draws in, centred on (0, 0).
  static final Vector2 viewSize = Vector2(420, 600);

  /// The world size this puzzle draws in. Room-based puzzles use the
  /// rooms' full 420×760.
  Vector2 get worldSize => viewSize;

  double time = 0;

  @override
  Color backgroundColor() => const Color(0xFF0E0809);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = worldSize;
    world.add(_PuzzleView());
  }

  /// Draws the puzzle in world units.
  void paint(Canvas canvas);

  /// A tap at [p] in world units.
  void tapAt(Offset p) {}

  /// Drag events in world units, for puzzles that need them.
  void dragStart(Offset p) {}
  void dragMove(Offset p) {}
  void dragEnd() {}

  Offset _local(Vector2 canvas) => camera.globalToLocal(canvas).toOffset();

  @override
  void onTapUp(TapUpEvent event) {
    if (!solved.value) tapAt(_local(event.canvasPosition));
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (!solved.value) dragStart(_local(event.canvasPosition));
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (!solved.value) dragMove(_local(event.canvasEndPosition));
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    dragEnd();
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
  }
}

class _PuzzleView extends Component with HasGameReference<StoryPuzzleGame> {
  @override
  void render(Canvas canvas) => game.paint(canvas);
}

/// Makes the game for [spec]'s puzzle type.
StoryPuzzleGame buildPuzzle(PuzzleSpec spec, StoryRunner runner) => switch (spec.type) {
  PuzzleType.switches => SwitchesGame(spec.config! as SwitchesConfig),
  PuzzleType.match => MatchGame(spec.config! as MatchConfig),
  PuzzleType.codeLock => CodeLockGame(spec.config! as CodeLockConfig),
  PuzzleType.cipher => CipherGame(spec.config! as CipherConfig),
  PuzzleType.logicGrid => LogicGridGame(spec.config! as LogicGridConfig),
  PuzzleType.present => PresentGame(
    spec.config! as PresentConfig,
    evidence: [for (final e in runner.story.evidence) if (runner.progress.evidence.contains(e.id)) e],
    names: {for (final e in runner.story.extraSpeakers.entries) e.key: e.value.$1, for (final s in runner.story.suspects) s.id: s.name},
  ),
  PuzzleType.soundSearch => SoundSearchGame(spec.config! as SoundSearchConfig),
  PuzzleType.jigsaw => JigsawGame(spec.config! as JigsawConfig),
  PuzzleType.spotDiff => SpotDiffGame(spec.config! as SpotDiffConfig),
  PuzzleType.phoneUnlock => PhoneUnlockGame(spec.config! as PhoneUnlockConfig),
  PuzzleType.fingerprint => FingerprintGame(spec.config! as FingerprintConfig),
  PuzzleType.evidenceBoard => EvidenceBoardGame(spec.config! as EvidenceBoardConfig),
  PuzzleType.logReader => LogReaderGame(spec.config! as LogReaderConfig),
  PuzzleType.timetable => TimetableGame(spec.config! as TimetableConfig),
  PuzzleType.callTagger => CallTaggerGame(spec.config! as CallTaggerConfig),
  PuzzleType.hide => HideGame(spec.config! as HideConfig, shocksOn: runner.progress.jumpScares),
  PuzzleType.roomSearch => () {
    final c = spec.config! as RoomSearchConfig;
    return RoomSearchGame(runner.story.room(c.roomId), c.targets, hotspotShown: runner.hotspotShown);
  }(),
};
