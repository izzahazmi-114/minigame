import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/cook_data.dart';
import 'package:minigame/cooking/engine/cook_progress.dart';
import 'package:minigame/cooking/engine/cook_runner.dart';
import 'package:minigame/cooking/engine/grading.dart';
import 'package:minigame/cooking/moves/cook_move.dart';
import 'package:minigame/cooking/moves/knead.dart';
import 'package:minigame/cooking/moves/plate.dart';
import 'package:minigame/cooking/moves/roll_balls.dart';
import 'package:minigame/cooking/moves/tie.dart';
import 'package:minigame/cooking/ui/cook_step_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixture.dart';

Vector2 v(Offset o) => Vector2(o.dx, o.dy);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // C1: a finger held still on the dough must pinch a ball.
  testWidgets('holding still on the dough and lifting pinches a ball', (t) async {
    final game = RollBallsGame(const MoveSpec(kind: MoveKind.rollBalls, instruction: '', food: FoodId.pandanDough, count: 4));
    await t.pumpWidget(MaterialApp(home: GameWidget(game: game)));
    await t.pump();
    await t.pump();
    final at = game.camera.localToGlobal(v(RollBallsGame.lump));
    final g = await t.startGesture(at.toOffset());
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await g.up();
    await t.pump();
    expect(game.logic.balls.length, 1);
    // Held 1.2 s from touch-down: a full-size pinch.
    expect(game.logic.balls.first.size, greaterThan(0.8));
  });

  // I1: knead follows the one-finger rule.
  test('knead ignores a second finger', () {
    final k = KneadGame(const MoveSpec(kind: MoveKind.knead, instruction: '', food: FoodId.pandanDough));
    k.pointerDown(1, Vector2(-80, 0));
    k.pointerDown(2, Vector2(0, 100));
    k.pointerMove(2, Vector2(150, 100));
    k.pointerUp(2);
    expect(k.logic.folds, 0);
    k.pointerMove(1, Vector2(80, 0));
    k.pointerUp(1);
    expect(k.logic.folds, 1);
  });

  test('knead judges a push that leaves the board at its last point on the board', () {
    final k = KneadGame(const MoveSpec(kind: MoveKind.knead, instruction: '', food: FoodId.pandanDough));
    k.pointerDown(1, Vector2(-80, 0));
    k.pointerMove(1, Vector2(-40, 0)); // only 40 along
    k.pointerMove(1, Vector2(400, 0)); // off the board
    k.pointerUp(1);
    expect(k.logic.folds, 0);
  });

  // I2: a guided knot keeps its place when the finger lifts.
  test('a guided knot can be traced in several strokes', () {
    final tie = TieGame(const MoveSpec(kind: MoveKind.tie, instruction: '', food: FoodId.pandanLeaf), guided: true);
    final p = tie.logic.path;
    final half = p.length ~/ 2;
    tie.traceStroke(p.sublist(0, half));
    expect(tie.logic.next, half);
    tie.traceStroke(p.sublist(half - 1));
    expect(tie.outcome.value, isA<Graded>());
  });

  // I3: turning guided keeps what's been done.
  test('becoming guided keeps placed items and widens the snap', () {
    final plate = PlateGame(const MoveSpec(kind: MoveKind.plate, instruction: '', food: FoodId.ice, count: 3));
    plate.dropItem(0, plate.logic.targets[0]);
    plate.becomeGuided();
    expect(plate.guided, isTrue);
    expect(plate.logic.placed[0], isNotNull);
    expect(plate.logic.snap, 70);
  });

  test('becoming guided widens the knot tolerance', () {
    final tie = TieGame(const MoveSpec(kind: MoveKind.tie, instruction: '', food: FoodId.pandanLeaf))..becomeGuided();
    expect(tie.logic.tolerance, 40);
  });

  testWidgets('a no-fail move turns guided in place after three tries', (t) async {
    final runner = CookRunner(fixtureStory(), CookProgress(), save: SaveSpy().call)..open(1); // B: knead, can't fail
    final built = <CookMove>[];
    final nav = GlobalKey<NavigatorState>();
    await t.pumpWidget(MaterialApp(navigatorKey: nav, home: const Scaffold(body: Text('book'))));
    nav.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => CookStepScreen(
          runner: runner,
          buildGame: (spec, {guided = false}) {
            final g = KneadGame(spec, guided: guided);
            built.add(g);
            return g;
          },
        ),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    final game = built.single as KneadGame;
    game.knead(const Offset(-80, 0), const Offset(80, 0), 0.5); // one fold done
    for (var i = 0; i < 3; i++) {
      game.knead(Offset.zero, const Offset(20, 0), 0.2); // too short: a try
    }
    await t.pump();
    expect(built.length, 1, reason: 'no fresh game');
    expect(game.guided, isTrue);
    expect(game.logic.folds, 1);
  });
}
