import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/cooking/engine/grading.dart';

void main() {
  test('dishStars rounds half up', () {
    expect(dishStars([3, 2]), 3);
    expect(dishStars([2, 2, 1]), 2);
    expect(dishStars([1, 2]), 2);
    expect(dishStars([1, 1, 2]), 1);
    expect(dishStars([]), 1);
  });

  test('two failures turn the next try guided', () {
    final t = AttemptTracker(canFail: true);
    t.fail();
    expect(t.guided, isFalse);
    t.fail();
    expect(t.guided, isTrue);
  });

  test('non-failing moves turn guided after 3 tries or 45 s', () {
    final a = AttemptTracker(canFail: false);
    a.tryAgain();
    a.tryAgain();
    expect(a.guided, isFalse);
    a.tryAgain();
    expect(a.guided, isTrue);
    final b = AttemptTracker(canFail: false)..tick(44);
    expect(b.guided, isFalse);
    b.tick(1);
    expect(b.guided, isTrue);
  });

  test('time alone never guides a move that can fail', () {
    final t = AttemptTracker(canFail: true)..tick(100);
    expect(t.guided, isFalse);
  });

  test('Graded asserts its range', () {
    expect(() => Graded(0), throwsA(isA<AssertionError>()));
    expect(() => Graded(4), throwsA(isA<AssertionError>()));
    expect(Graded(2).grade, 2);
  });
}
