import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/services/sound.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/puzzles/call_tagger/call_tagger_game.dart';
import 'package:minigame/stories/puzzles/call_tagger/call_tagger_logic.dart';
import 'package:minigame/stories/puzzles/puzzle_paint.dart';
import 'package:minigame/stories/puzzles/story_puzzle.dart';

import 'fixtures.dart';
import 'real_fonts.dart';

const List<CallTag> tags = [
  CallTag('voice', 'Voice'),
  CallTag('rain', 'Rain'),
  CallTag('knock', 'Knock'),
  CallTag('chime', 'Chime'),
  CallTag('train', 'Train'),
  CallTag('drop', 'Line drops'),
  CallTag('thunder', 'Thunder'),
  CallTag('horn', 'Car horn'),
];

const CallTaggerConfig aired = CallTaggerConfig(
  length: 41,
  tags: tags,
  events: [
    CallEvent(at: 1, tag: 'rain', caption: 'Rain, hard', sfx: Sfx.rain),
    CallEvent(at: 6, tag: 'voice', caption: '"Rina… he\'s here."', sfx: Sfx.whisper),
    CallEvent(at: 12, tag: 'chime', caption: 'Two notes, far off', sfx: Sfx.stationChime),
    CallEvent(at: 14.5, tag: 'train', caption: 'A low rumble', sfx: Sfx.trainRumble),
    CallEvent(at: 22, tag: 'knock', caption: 'Banging on a door', sfx: Sfx.thud),
    CallEvent(at: 41, tag: 'drop', caption: 'The line goes dead', sfx: Sfx.radioStatic),
  ],
);

const CallTaggerConfig backup = CallTaggerConfig(
  length: 60,
  tags: [...tags, CallTag('man', "A man's voice")],
  compareTo: aired,
  events: [
    CallEvent(at: 1, tag: 'rain', caption: 'Rain, hard'),
    CallEvent(at: 6, tag: 'voice', caption: '"Rina… he\'s here."'),
    CallEvent(at: 12, tag: 'chime', caption: 'Two notes, far off'),
    CallEvent(at: 14.5, tag: 'train', caption: 'A low rumble'),
    CallEvent(at: 22, tag: 'knock', caption: 'Banging on a door'),
    CallEvent(at: 47, tag: 'man', caption: '"Kak Liza, breathe. I\'m here."'),
  ],
);

void main() {
  setUpAll(loadRealFonts);

  test('hits within tolerance', () {
    final t = CallTagger(aired)..seek(6.8);
    expect(t.tag('voice'), TagResult.hit);
  });

  test('misses outside tolerance or wrong tag', () {
    final t = CallTagger(aired)..seek(8.5);
    expect(t.tag('voice'), TagResult.miss);
    t.seek(6);
    expect(t.tag('rain'), TagResult.miss);
    expect(t.tagged, isEmpty);
  });

  test('retag is a no-op', () {
    final t = CallTagger(aired)..seek(6);
    expect(t.tag('voice'), TagResult.hit);
    expect(t.tag('voice'), TagResult.already);
    expect(t.tagged.length, 1);
  });

  test('tag at the very end', () {
    final t = CallTagger(aired)..seek(41);
    expect(t.tag('drop'), TagResult.hit);
  });

  test('playhead clamps', () {
    final t = CallTagger(aired)..seek(-5);
    expect(t.playhead, 0);
    t.seek(99);
    expect(t.playhead, 41);
  });

  test('decoys never solve', () {
    final t = CallTagger(aired);
    for (final e in aired.events) {
      t.seek(e.at);
      t.tag('thunder');
      t.tag('horn');
    }
    expect(t.solved, isFalse);
    expect(t.tagged, isEmpty);
  });

  test('solved after every event', () {
    final t = CallTagger(aired);
    for (final e in aired.events) {
      expect(t.solved, isFalse);
      t.seek(e.at);
      expect(t.tag(e.tag), TagResult.hit);
    }
    expect(t.solved, isTrue);
  });

  test('crossed is half-open', () {
    final t = CallTagger(aired);
    expect(t.crossed(0, 6).map((e) => e.tag), ['rain', 'voice']);
    expect(t.crossed(6, 12).map((e) => e.tag), ['chime']);
  });

  test('heard lists events up to the playhead', () {
    final t = CallTagger(aired)..seek(12);
    expect(t.heard.map((e) => e.tag), ['rain', 'voice', 'chime']);
  });

  test('callTaggerProblems flags bad configs', () {
    expect(callTaggerProblems(aired), isEmpty);
    expect(callTaggerProblems(backup), isEmpty);
    const late = CallTaggerConfig(length: 41, tags: tags, events: [CallEvent(at: 50, tag: 'rain', caption: 'x')]);
    expect(callTaggerProblems(late), isNotEmpty);
    const unknown = CallTaggerConfig(length: 41, tags: tags, events: [CallEvent(at: 5, tag: 'nope', caption: 'x')]);
    expect(callTaggerProblems(unknown), isNotEmpty);
    const empty = CallTaggerConfig(length: 41, tags: tags, events: []);
    expect(callTaggerProblems(empty), isNotEmpty);
    const noDecoy = CallTaggerConfig(length: 41, tags: [CallTag('rain', 'Rain')], events: [CallEvent(at: 5, tag: 'rain', caption: 'x')]);
    expect(callTaggerProblems(noDecoy), isNotEmpty);
  });

  GameTester<StoryPuzzleGame>(() => CallTaggerGame(aired), gameSize: Vector2(420, 600)).testGameWidget('solvable with sound off', verify: (game, tester) async {
    Sound.on.value = false;
    final g = game as CallTaggerGame;
    expect(g.captionsShown, isEmpty);
    for (final e in aired.events) {
      g.tapAt(g.barPointAt(e.at));
      expect(g.captionsShown, contains(e.caption));
      final i = tags.indexWhere((t) => t.id == e.tag);
      g.tapAt(g.tagButton(i).center);
    }
    expect(g.solved.value, isTrue);
    Sound.on.value = true;
  });

  GameTester<StoryPuzzleGame>(() => CallTaggerGame(aired), gameSize: Vector2(420, 600)).testGameWidget('a wrong tag is refused', verify: (game, tester) async {
    final g = game as CallTaggerGame;
    g.tapAt(g.barPointAt(6));
    g.tapAt(g.tagButton(tags.indexWhere((t) => t.id == 'thunder')).center);
    expect(g.tagger.tagged, isEmpty);
    expect(g.solved.value, isFalse);
  });

  GameTester<StoryPuzzleGame>(() => CallTaggerGame(aired), gameSize: Vector2(420, 600)).testGameWidget('playing moves the playhead', verify: (game, tester) async {
    final g = game as CallTaggerGame;
    g.tapAt(CallTaggerGame.playButton.center);
    game.update(2.0);
    expect(g.tagger.playhead, closeTo(2.0, 0.01));
    g.tapAt(CallTaggerGame.playButton.center);
    game.update(2.0);
    expect(g.tagger.playhead, closeTo(2.0, 0.01));
  });

  GameTester<StoryPuzzleGame>(() => CallTaggerGame(backup), gameSize: Vector2(320, 568)).testGameWidget('fits a small phone', verify: (game, tester) async {
    final g = game as CallTaggerGame;
    const view = Rect.fromLTWH(-210, -300, 420, 600);
    for (var i = 0; i < backup.tags.length; i++) {
      final r = g.tagButton(i);
      expect(view.contains(r.topLeft) && view.contains(r.bottomRight), isTrue, reason: backup.tags[i].label);
      expect(r.height, greaterThanOrEqualTo(44));
    }
    drawTextOverflows = 0;
    g.tapAt(g.barPointAt(50));
    game.update(0.5);
    game.render(Canvas(PictureRecorder()));
    expect(drawTextOverflows, 0);
  });

  GameTester<StoryPuzzleGame>(() => CallTaggerGame(backup), gameSize: Vector2(320, 568)).testGameWidget('an overshoot snaps back to the sound you just passed', verify: (game, tester) async {
    final g = game as CallTaggerGame;
    // 1.5 s past the knock: outside the 1 s tolerance, but within a finger.
    g.tapAt(g.barPointAt(23.5));
    expect(g.tagger.playhead, 22);
    g.tapAt(g.tagButton(backup.tags.indexWhere((t) => t.id == 'knock')).center);
    expect(g.tagger.tagged, hasLength(1));
  });

  GameTester<StoryPuzzleGame>(() => CallTaggerGame(backup), gameSize: Vector2(320, 568)).testGameWidget('no snap forward to a sound not yet heard', verify: (game, tester) async {
    final g = game as CallTaggerGame;
    g.tapAt(g.barPointAt(20.5));
    expect(g.tagger.playhead, closeTo(20.5, 0.05));
  });

  test('buildPuzzle makes a CallTaggerGame', () {
    final runner = StoryRunner(testCase(), CaseProgress());
    const spec = PuzzleSpec(id: 'p', type: PuzzleType.callTagger, title: 'The call', intro: 'Listen.', hints: ['a', 'b', 'c'], config: aired);
    expect(buildPuzzle(spec, runner), isA<CallTaggerGame>());
  });
}
