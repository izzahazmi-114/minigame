import '../engine/cook_data.dart';

const _n = Speaker.nenek;
const _a = Speaker.atuk;
const _x = Speaker.narrator;

/// Chapter 1: the first afternoon, and the gentlest dish.
const chapterMilo = CookChapter(
  id: 'milo',
  title: 'Milo Ais',
  dish: FoodId.miloAis,
  beats: [
    TalkBeat([
      Line(_x, 'The bus drops you at the end of the kampung road. Chickens scatter. The wooden house on stilts looks exactly as you remember.'),
      Line(_n, 'Cu! Come, come, let Nenek look at you. So tall already!'),
      Line(_n, 'Such a long trip in this heat. You must be thirsty.'),
      Line(_n, 'This holiday, Nenek will teach you all my recipes, one by one. Before Hari Raya, the whole book.'),
      Line(_n, 'But first, something easy. Milo ais! Wash your hands, then come to the kitchen.'),
    ]),
    CookBeat(
      'scoop',
      MoveSpec(kind: MoveKind.scoop, instruction: 'Scoop four spoons of Milo into the glass.', food: FoodId.milo, target: 0.4),
    ),
    CookBeat(
      'water',
      MoveSpec(
        kind: MoveKind.pour,
        instruction: 'Pour hot water up to the red line.',
        food: FoodId.hotWater,
        target: 0.55,
        failLine: 'Aiyo, it spilled! Never mind, cu. Nenek has a cloth. Again, slowly.',
      ),
    ),
    CookBeat(
      'stir',
      MoveSpec(kind: MoveKind.stir, instruction: 'Stir it round and round until there are no lumps.', food: FoodId.milo, seconds: 12),
    ),
    CookBeat(
      'milk',
      MoveSpec(
        kind: MoveKind.pour,
        instruction: 'Now the condensed milk. Squeeze it in, just to the line.',
        food: FoodId.condensedMilk,
        target: 0.35,
        failLine: 'Too sweet, too sweet! Your teeth will run away. Try again, cu.',
      ),
    ),
    TalkBeat([
      Line(_a, '*Yawn*… Is that Milo I smell? Who is making Milo in my kitchen?'),
      Line(_n, 'Your kitchen? Hah! Go back to your nap, old man.'),
      Line(_a, 'Cu! You came! Make one for Atuk also, ya? Lots of ice.'),
    ]),
    CookBeat(
      'ice',
      MoveSpec(kind: MoveKind.plate, instruction: 'Drop the ice cubes into the glass.', food: FoodId.ice, count: 4),
    ),
    MemoryBeat("Atuk's Milo", [
      Line(_n, 'When Atuk still worked in the paddy field, he came home every evening covered in mud.'),
      Line(_n, 'And every evening, before he even washed, he made two glasses of Milo ais.'),
      Line(_n, 'He always said, "This one is for me." Then he gave it to me.'),
      Line(_n, 'Forty years, cu. He still says it.'),
    ], 'atuk_milo'),
    PlateUpBeat(FoodId.miloAis, 'Four spoons, hot water, a little milk, lots of ice. And give the first glass away. — Nenek'),
  ],
);
