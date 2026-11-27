import '../engine/cook_data.dart';

const _n = Speaker.nenek;
const _x = Speaker.narrator;

/// Chapter 2: little green balls with a sweet surprise inside.
const chapterOnde = CookChapter(
  id: 'onde',
  title: 'Onde-Onde',
  dish: FoodId.ondeOnde,
  beats: [
    TalkBeat([
      Line(_x, 'Morning. Rain taps on the zinc roof. Nenek is already in the kitchen, humming.'),
      Line(_n, 'Rainy days are for kuih, cu. Today, onde-onde!'),
      Line(_n, 'The green is from pandan leaves. Nenek squeezed the juice already. Smell it… wangi, kan?'),
      Line(_n, 'First the dough. Push it, fold it, push it again. Don\'t be shy with it.'),
    ]),
    CookBeat('knead', MoveSpec(kind: MoveKind.knead, instruction: 'Knead the pandan dough: push it one way, then back.', food: FoodId.pandanDough, count: 6)),
    CookBeat('balls', MoveSpec(kind: MoveKind.rollBalls, instruction: 'Pinch off the dough and roll it into little balls, all the same size.', food: FoodId.pandanDough, count: 6)),
    TalkBeat([
      Line(_n, 'Now the secret. A small piece of gula melaka goes inside each one.'),
      Line(_n, 'When you bite it, the sugar bursts. Very nice!'),
    ]),
    CookBeat('fill', MoveSpec(kind: MoveKind.plate, instruction: 'Tuck a piece of gula melaka into each ball.', food: FoodId.gulaMelaka, count: 6)),
    MemoryBeat("Mama's first batch", [
      Line(_n, 'Your Mama was eight when she first made these.'),
      Line(_n, 'She put in so much gula melaka! Too much. Nenek said, "Sikit saja, sayang." She didn\'t listen.'),
      Line(_n, 'In the pot… pop! Pop! Pop! Every single one burst open. Sugar everywhere!'),
      Line(_n, 'She cried and cried. Then Atuk ate them all from the pot and said they were the best he ever had.'),
    ], 'mama_onde'),
    CookBeat(
      'boil',
      MoveSpec(
        kind: MoveKind.floatScoop,
        instruction: 'Boil them. When one floats to the top, scoop it out quickly!',
        food: FoodId.ondeOnde,
        count: 6,
        failLine: 'Pop! Hahaha, just like your Mama! Fresh ones, cu. Watch them closely this time.',
      ),
    ),
    CookBeat('coconut', MoveSpec(kind: MoveKind.plate, instruction: 'Roll each one in the grated coconut.', food: FoodId.ondeOnde, count: 6)),
    PlateUpBeat(FoodId.ondeOnde, 'Only a little gula melaka, sayang. Sikit saja. Trust Nenek. — Nenek'),
  ],
);
