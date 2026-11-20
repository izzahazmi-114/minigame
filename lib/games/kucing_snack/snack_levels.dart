import 'package:flame/components.dart' show Vector2;

import 'snack_logic.dart';

Vector2 _v(double x, double y) => Vector2(x, y);

/// The levels, easiest first. Stars and the cat sit on the path that each
/// level's known answer takes, so every star can be collected.
List<SnackLevel> buildSnackLevels() => [
  SnackLevel(
    hint: 'Swipe across the string to cut it.',
    snack: _v(0, -110),
    ropes: [(_v(0, -230), 120)],
    cat: _v(0, 250),
    stars: [_v(0, 0), _v(0, 90), _v(0, 180)],
    solution: const [SnackAction.cut(0.4, 0)],
  ),
  SnackLevel(
    hint: 'Let it swing, then cut as it heads for the cat.',
    snack: _v(-130, -125),
    ropes: [(_v(0, -200), 150)],
    cat: _v(166, 240),
    stars: [_v(-33, -53), _v(54, 17), _v(108, 104)],
    solution: const [SnackAction.cut(0.6, 0)],
  ),
  SnackLevel(
    hint: 'Cut one string, then the other at the right moment.',
    snack: _v(0, -100),
    ropes: [(_v(-130, -220), 177), (_v(130, -220), 177)],
    cat: _v(132, 245),
    stars: [_v(52, -44), _v(95, 71), _v(121, 185)],
    spikes: [Spikes(_v(-200, 300), _v(60, 300))],
    solution: const [SnackAction.cut(0.2, 0), SnackAction.cut(0.55, 1)],
  ),
  SnackLevel(
    hint: 'Drop the snack into the bubble and let it float.',
    snack: _v(-110, 60),
    ropes: [(_v(-110, -40), 100)],
    bubbles: [_v(-110, 200)],
    cat: _v(-110, -150),
    stars: [_v(-110, 130), _v(-110, 20), _v(-110, -80)],
    solution: const [SnackAction.cut(0.2, 0)],
  ),
  SnackLevel(
    hint: 'One long swing. Time your cut.',
    snack: _v(-140, -60),
    ropes: [(_v(-20, -230), 208)],
    cat: _v(136, 248),
    stars: [_v(3, -14), _v(65, 58), _v(122, 202)],
    spikes: [Spikes(_v(-200, 260), _v(40, 260))],
    solution: const [SnackAction.cut(0.8, 0)],
  ),
  SnackLevel(
    hint: 'Three strings: which two go first?',
    snack: _v(0, -60),
    ropes: [(_v(-150, -200), 205), (_v(150, -200), 205), (_v(0, -250), 190)],
    cat: _v(90, 245),
    stars: [_v(15, -46), _v(48, 25), _v(78, 167)],
    solution: const [SnackAction.cut(0.2, 2), SnackAction.cut(0.25, 0), SnackAction.cut(0.5, 1)],
  ),
  SnackLevel(
    hint: 'The hook grabs the snack as it falls past.',
    snack: _v(-120, -200),
    ropes: [(_v(-120, -250), 50)],
    hooks: [(_v(-30, 0), 110)],
    cat: _v(84, 245),
    stars: [_v(-120, -89), _v(-23, 107), _v(82, 125)],
    solution: const [SnackAction.cut(0.2, 0), SnackAction.cut(1.7, 1)],
  ),
  SnackLevel(
    hint: 'Tap the bubble to pop it before it hits the spikes.',
    snack: _v(-120, 30),
    ropes: [(_v(-60, -50), 100)],
    bubbles: [_v(-60, 80)],
    spikes: [Spikes(_v(-150, -170), _v(150, -170))],
    cat: _v(128, 235),
    stars: [_v(-39, 60), _v(37, -13), _v(100, -24)],
    solution: const [SnackAction.cut(0.4, 0), SnackAction.popBubble(1.8)],
  ),
];
