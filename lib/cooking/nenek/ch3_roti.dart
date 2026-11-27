import '../engine/cook_data.dart';

const _n = Speaker.nenek;
const _a = Speaker.atuk;
const _x = Speaker.narrator;

/// Chapter 3: the dish that brought Nenek and Atuk together.
const chapterRoti = CookChapter(
  id: 'roti',
  title: 'Roti Canai',
  dish: FoodId.roti,
  beats: [
    TalkBeat([
      Line(_x, 'Atuk is reading the newspaper on the verandah, pretending not to watch the kitchen.'),
      Line(_n, 'Today is a hard one, cu. Roti canai. Even grown-ups get this wrong.'),
      Line(_a, 'Your Nenek makes the best roti canai in the whole state. I would know.'),
      Line(_n, 'Hish, don\'t listen to him. Come. The dough has rested all night with oil. Knead it first.'),
    ]),
    CookBeat('knead', MoveSpec(kind: MoveKind.knead, instruction: 'Knead the oiled dough until it\'s soft and smooth.', food: FoodId.rotiDough, count: 6)),
    CookBeat(
      'spread',
      MoveSpec(
        kind: MoveKind.spread,
        instruction: 'Spread it out paper-thin. Gently, so it doesn\'t tear!',
        food: FoodId.rotiDough,
        failLine: 'A hole! Never mind, cu. Nenek tore so many when I was learning. Another ball of dough.',
      ),
    ),
    CookBeat('fold', MoveSpec(kind: MoveKind.fold, instruction: 'Fold it into a square: left, right, top, bottom.', food: FoodId.rotiDough)),
    CookBeat(
      'fry',
      MoveSpec(
        kind: MoveKind.fryFlip,
        instruction: 'Fry it on the hot griddle. Flip it when it\'s golden.',
        food: FoodId.roti,
        count: 2,
        failLine: 'Burnt! Aiyo, the smoke! Open the window, cu. We try again.',
      ),
    ),
    CookBeat('scrunch', MoveSpec(kind: MoveKind.knead, instruction: 'Now scrunch it up with both hands to make it fluffy!', food: FoodId.roti, count: 3)),
    MemoryBeat('The mamak stall', [
      Line(_n, 'When I was young, I worked at a mamak stall in town, making roti.'),
      Line(_n, 'One day a skinny boy came and ordered one roti canai. The next day, again. And the next day.'),
      Line(_n, 'For one whole month, every single day! One roti canai, kosong.'),
      Line(_n, 'Finally I asked him, "You don\'t get bored?" He said, "I don\'t come for the roti."'),
      Line(_a, 'I still don\'t get bored.'),
    ], 'mamak_stall'),
    CookBeat(
      'dhal',
      MoveSpec(
        kind: MoveKind.pour,
        instruction: 'Pour the dhal into the side bowl.',
        food: FoodId.dhal,
        target: 0.6,
        failLine: 'Overflowing! Dhal on the table… Atuk will happily eat it. Again, cu.',
      ),
    ),
    PlateUpBeat(FoodId.roti, 'Thin like paper, fold like a letter, and serve it to someone who keeps coming back. — Nenek'),
  ],
);
