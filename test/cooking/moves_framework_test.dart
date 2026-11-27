import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/cook_data.dart';
import 'package:minigame/cooking/engine/cook_progress.dart';
import 'package:minigame/cooking/engine/cook_runner.dart';
import 'package:minigame/cooking/engine/grading.dart';
import 'package:minigame/cooking/moves/cook_move.dart';
import 'package:minigame/cooking/moves/scoop.dart';
import 'package:minigame/cooking/ui/cook_step_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixture.dart';

const pourSpec = MoveSpec(kind: MoveKind.pour, instruction: 'Pour.', food: FoodId.hotWater);

/// Records strokes so the pointer guard can be checked.
class StrokeRecorder extends CookMove {
  StrokeRecorder() : super(pourSpec);
  final List<String> log = [];

  @override
  void onStrokeStart(Vector2 p) => log.add('start ${p.x.round()},${p.y.round()}');
  @override
  void onStroke(Vector2 p) => log.add('move ${p.x.round()},${p.y.round()}');
  @override
  void onStrokeEnd() => log.add('end');
}

/// Fails as soon as it loads, and remembers how it was built.
class FailingMove extends CookMove {
  FailingMove(super.spec, {super.guided, required this.built}) {
    built.add(guided);
  }
  final List<bool> built;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    finish(const Failed());
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('guided failure becomes grade 1', () {
    final m = buildMove(pourSpec, guided: true)..finish(const Failed());
    expect(m.outcome.value, Graded(1));
  });

  test('an unguided failure stays a failure', () {
    final m = buildMove(pourSpec)..finish(const Failed());
    expect(m.outcome.value, isA<Failed>());
  });

  test('outcome is set once', () {
    final m = buildMove(pourSpec)
      ..finish(Graded(3))
      ..finish(Graded(1));
    expect(m.outcome.value, Graded(3));
  });

  test('second pointer is ignored and drag-off ends the stroke', () {
    final m = StrokeRecorder();
    m.pointerDown(1, Vector2(0, 0));
    m.pointerDown(2, Vector2(50, 50));
    m.pointerMove(2, Vector2(60, 60));
    m.pointerMove(1, Vector2(10, 0));
    m.pointerMove(1, Vector2(0, 500)); // off the board
    m.pointerMove(1, Vector2(20, 0));
    m.pointerUp(1);
    expect(m.log, ['start 0,0', 'move 10,0', 'end']);
    // A new touch works again.
    m.pointerDown(3, Vector2(5, 5));
    expect(m.log.last, 'start 5,5');
  });

  test('tries are counted', () {
    final m = StrokeRecorder()
      ..tried()
      ..tried();
    expect(m.tries.value, 2);
  });

  test('scoop grades by fill', () {
    final s = ScoopLogic(target: 0.6)..add(0.62);
    expect(s.grade, 3);
    s.add(0.13);
    expect(s.grade, 2);
    s.add(0.2);
    expect(s.grade, 1);
  });

  test('scoop fill never goes past full', () {
    final s = ScoopLogic(target: 0.6)..add(3);
    expect(s.fill, 1);
  });

  testWithGame<ScoopGame>('a scoop game finishes with a grade', () => ScoopGame(const MoveSpec(kind: MoveKind.scoop, instruction: 'Scoop.', food: FoodId.milo, target: 0.5)), (game) async {
    for (var i = 0; i < 5; i++) {
      game.scoopOnce();
    }
    game.done();
    expect(game.outcome.value, Graded(3));
  });

  testWidgets('failure shows Nenek\'s line and retries guided', (tester) async {
    final runner = CookRunner(fixtureStory(), CookProgress(), save: SaveSpy().call)
      ..open(0)
      ..next();
    final built = <bool>[];
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(navigatorKey: nav, home: const Scaffold(body: Text('book'))));
    nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => CookStepScreen(runner: runner, buildGame: (spec, {guided = false}) => FailingMove(spec, guided: guided, built: built))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pour to the line.'), findsOneWidget);
    expect(find.text('Aiyo, never mind, cu. Again!'), findsOneWidget);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(built, [false, false, true]);
    // The guided try can't fail: it scores 1 and the step ends.
    expect(runner.progress.of('A').grades['a1'], 1);
    expect(find.text('book'), findsOneWidget);
  });

  testWidgets('leaving with the exit button reports nothing', (tester) async {
    final spy = SaveSpy();
    final runner = CookRunner(fixtureStory(), CookProgress(), save: spy.call)
      ..open(0)
      ..next();
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(navigatorKey: nav, home: const Scaffold(body: Text('book'))));
    nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => CookStepScreen(runner: runner)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('cook_exit')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('book'), findsOneWidget);
    expect(spy.count, 0);
    expect((runner.beat as CookBeat).id, 'a1');
  });
}
