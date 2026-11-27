import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/cook_data.dart';
import 'package:minigame/cooking/engine/cook_progress.dart';
import 'package:minigame/cooking/engine/cook_runner.dart';
import 'package:minigame/cooking/engine/grading.dart';

import 'fixture.dart';

void main() {
  late SaveSpy spy;
  CookRunner runner([CookProgress? p]) => CookRunner(fixtureStory(), p ?? CookProgress(), save: spy.call);

  setUp(() => spy = SaveSpy());

  void playA(CookRunner r, int grade) {
    r.open(0);
    r.next(); // talk
    r.report(Graded(grade));
    r.report(Graded(grade));
    r.next(); // plate-up ends the chapter
  }

  test('walks talk, cook, plate and finishes', () {
    final r = runner()..open(0);
    expect(r.beat, isA<TalkBeat>());
    r.next();
    expect((r.beat as CookBeat).id, 'a1');
    r.report(Graded(3));
    expect((r.beat as CookBeat).id, 'a2');
    r.report(Graded(2));
    expect(r.beat, isA<PlateUpBeat>());
    expect(r.stars, 3);
    r.next();
    expect(r.progress.of('A').bestStars, 3);
    expect(r.unlocked(1), isTrue);
    expect(r.chapterDone, isTrue);
  });

  test('failure does not advance and turns guided after two', () {
    final r = runner()..open(0);
    r.next();
    final saves = spy.count;
    r.report(const Failed());
    expect(r.attempt.guided, isFalse);
    r.report(const Failed());
    expect((r.beat as CookBeat).id, 'a1');
    expect(r.attempt.guided, isTrue);
    expect(spy.count, saves);
  });

  test('a new cook step gets a fresh attempt', () {
    final r = runner()..open(0);
    r.next();
    r.report(const Failed());
    r.report(Graded(2));
    expect(r.attempt.failures, 0);
    expect(r.attempt.canFail, isFalse); // a2 is a scoop
  });

  test('resumes at the start of an unfinished step', () {
    final r = runner()..open(0);
    r.next();
    r.report(Graded(3));
    final saved = CookProgress.fromJson(spy.last);
    final again = runner(saved)..open(0);
    expect((again.beat as CookBeat).id, 'a2');
    expect(again.progress.of('A').grades['a1'], 3);
    expect(again.attempt.failures, 0);
  });

  test('replay keeps other chapters and best stars', () {
    final r = runner();
    playA(r, 3);
    r.open(1);
    r.report(Graded(2)); // b1 done, B now on its plate-up
    final bResume = r.progress.of('B').resume;
    expect(bResume, greaterThan(0));
    playA(r, 1);
    expect(r.progress.of('A').bestStars, 3);
    expect(r.progress.of('B').resume, bResume);
    expect(r.progress.of('B').grades, {'b1': 2});
  });

  test('a better replay raises the best stars', () {
    final r = runner();
    playA(r, 1);
    expect(r.progress.of('A').bestStars, 1);
    playA(r, 3);
    expect(r.progress.of('A').bestStars, 3);
  });

  test('locked chapters', () {
    final r = runner();
    expect(r.unlocked(0), isTrue);
    expect(r.unlocked(1), isFalse);
  });

  test('saves after each graded step and at the end', () {
    final r = runner();
    playA(r, 2);
    expect(spy.count, 3);
  });
}
