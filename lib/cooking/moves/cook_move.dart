import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../services/sound.dart';
import '../art/cook_paint.dart';
import '../engine/cook_data.dart';
import '../engine/grading.dart';
import 'float_scoop.dart';
import 'fold.dart';
import 'fry_flip.dart';
import 'knead.dart';
import 'plate.dart';
import 'pound.dart';
import 'pour.dart';
import 'roll_balls.dart';
import 'scoop.dart';
import 'slice.dart';
import 'spread.dart';
import 'stir.dart';
import 'tie.dart';

/// A cooking step you do with your finger. Each move draws its scene, feeds
/// touches into its logic and calls [finish] once with how it went.
///
/// Only one finger counts: a second touch is ignored, and dragging off the
/// board ends the stroke.
abstract class CookMove extends FlameGame with DragCallbacks, TapCallbacks {
  CookMove(this.spec, {this.guided = false});

  static final Vector2 viewSize = Vector2(420, 760);
  static const Rect worldRect = Rect.fromLTRB(-210, -380, 210, 380);

  final MoveSpec spec;

  /// A guided try shows a guide and can't fail.
  bool guided;

  /// Turns this try guided without starting it again, so nothing done so far
  /// is lost.
  void becomeGuided() {
    if (guided) return;
    guided = true;
    onGuided();
  }

  /// Loosens the move's rules for a guided try (wider targets and so on).
  void onGuided() {}

  final ValueNotifier<MoveOutcome?> outcome = ValueNotifier(null);

  /// Unsuccessful tries on a move that can't fail (a wrong fold, a missed
  /// drop). The step screen turns the next try guided after a few.
  final ValueNotifier<int> tries = ValueNotifier(0);

  double time = 0;

  bool get isDone => outcome.value != null;

  @override
  Color backgroundColor() => const Color(0xFFE8C49A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(_MoveView());
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
  }

  /// Draws the move in world coordinates (centre (0, 0), 420×760), on top
  /// of the kitchen table.
  void paint(Canvas c) {}

  /// Ends the move. Only the first call counts. A guided try can't fail, so
  /// a failure there scores 1.
  void finish(MoveOutcome o) {
    if (isDone) return;
    outcome.value = guided && o is Failed ? Graded(1) : o;
  }

  void tried() => tries.value++;

  /// Plays a sound (silent in tests and before the app sets up audio).
  void sfx(Sfx s, {double volume = 0.7}) => Sound.play(s, volume: volume);

  double _loopIn = 0;

  /// Repeats [s] every [every] seconds while called from [update], for
  /// sizzling and bubbling.
  void sfxEvery(Sfx s, double every, double dt, {double volume = 0.5}) {
    _loopIn -= dt;
    if (_loopIn > 0) return;
    _loopIn = every;
    sfx(s, volume: volume);
  }

  /// A light vibration on phones; nothing where unsupported.
  void buzz({bool heavy = false}) {
    final call = heavy ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    call.catchError((Object _) {});
  }

  // ---- One-finger strokes ----

  int? _pointer;
  bool _strokeLive = false;

  /// A finger touched down at world point [p].
  void pointerDown(int id, Vector2 p) {
    if (_pointer != null || isDone) return;
    _pointer = id;
    _strokeLive = true;
    onStrokeStart(p);
  }

  void pointerMove(int id, Vector2 p) {
    if (id != _pointer || !_strokeLive) return;
    if (!worldRect.contains(p.toOffset())) {
      _strokeLive = false;
      onStrokeEnd();
      return;
    }
    onStroke(p);
  }

  void pointerUp(int id) {
    if (id != _pointer) return;
    _pointer = null;
    if (_strokeLive) {
      _strokeLive = false;
      onStrokeEnd();
    }
  }

  void onStrokeStart(Vector2 p) {}
  void onStroke(Vector2 p) {}
  void onStrokeEnd() {}

  /// A quick tap at world point [p], when no other finger is drawing.
  void onTap(Vector2 p) {}

  Vector2 _world(Vector2 canvasPosition) => camera.globalToLocal(canvasPosition);

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    pointerDown(event.pointerId, _world(event.canvasPosition));
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    pointerMove(event.pointerId, _world(event.canvasEndPosition));
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    pointerUp(event.pointerId);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    pointerUp(event.pointerId);
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (_pointer != null || isDone) return;
    onTap(_world(event.canvasPosition));
  }
}

/// Makes the right move for a step.
CookMove buildMove(MoveSpec spec, {bool guided = false}) => switch (spec.kind) {
  MoveKind.scoop => ScoopGame(spec, guided: guided),
  MoveKind.pour => PourGame(spec, guided: guided),
  MoveKind.plate => PlateGame(spec, guided: guided),
  MoveKind.stir => StirGame(spec, guided: guided),
  MoveKind.knead => KneadGame(spec, guided: guided),
  MoveKind.rollBalls => RollBallsGame(spec, guided: guided),
  MoveKind.floatScoop => FloatScoopGame(spec, guided: guided),
  MoveKind.spread => SpreadGame(spec, guided: guided),
  MoveKind.fold => FoldGame(spec, guided: guided),
  MoveKind.fryFlip => FryFlipGame(spec, guided: guided),
  MoveKind.slice => SliceGame(spec, guided: guided),
  MoveKind.pound => PoundGame(spec, guided: guided),
  MoveKind.tie => TieGame(spec, guided: guided),
};

class _MoveView extends Component with HasGameReference<CookMove> {
  @override
  void render(Canvas canvas) {
    drawTable(canvas);
    game.paint(canvas);
  }
}
