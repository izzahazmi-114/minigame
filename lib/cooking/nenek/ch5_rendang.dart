import '../engine/cook_data.dart';

const _n = Speaker.nenek;
const _a = Speaker.atuk;
const _m = Speaker.mama;
const _c = Speaker.cousin;
const _x = Speaker.narrator;

/// Chapter 5: Hari Raya, and the whole family at the table.
const chapterRendang = CookChapter(
  id: 'rendang',
  title: 'Rendang for Hari Raya',
  dish: FoodId.feast,
  beats: [
    TalkBeat([
      Line(_x, 'The day before Hari Raya. Pelita lamps line the path. The house smells of ketupat and new paint.'),
      Line(_n, 'Today is the most important dish, cu. Rendang. The family is coming tonight.'),
      Line(_n, 'Rendang cannot be rushed. It takes hours and hours, and lots of patience.'),
      Line(_a, 'Patience. That\'s why your Nenek married me. I am very patient.'),
      Line(_n, 'You are very slow. It\'s not the same! Come, cu, slice the lemongrass, shallots and ginger.'),
    ]),
    CookBeat('slice', MoveSpec(kind: MoveKind.slice, instruction: 'Slice the lemongrass, shallots and ginger.', food: FoodId.lemongrass, count: 5)),
    CookBeat(
      'rempah',
      MoveSpec(
        kind: MoveKind.pound,
        instruction: 'Pound them into rempah. Fine and smooth.',
        food: FoodId.rempah,
        failLine: 'Splash! The rempah is on the wall now. Hahaha. Steady, cu, again.',
      ),
    ),
    MemoryBeat("Nenek's first rendang", [
      Line(_n, 'My own Mak taught me rendang when I was your age, in this same kitchen.'),
      Line(_n, 'I stirred for three hours. My arm was so tired! I wanted to give up.'),
      Line(_n, 'Mak said, "Rendang is like family. You keep stirring, even when you are tired. That is what makes it good."'),
      Line(_n, 'Now you are stirring in this kitchen too.'),
    ], 'first_rendang'),
    CookBeat(
      'stir',
      MoveSpec(
        kind: MoveKind.stir,
        instruction: 'Stir the rendang slowly as it darkens. Keep going, don\'t let it burn!',
        food: FoodId.rendang,
        heat: true,
        seconds: 60,
        failLine: 'Burnt at the bottom… It happens, cu. Even to Nenek. We start a new pot. Keep stirring this time.',
      ),
    ),
    TalkBeat([
      Line(_x, 'Car doors slam outside. Voices. Laughter. Someone is shouting "Assalamualaikum!"'),
      Line(_m, 'Mak! Mak, we\'re here!'),
      Line(_n, 'Sayang! Come, come in. Look who has been cooking!'),
      Line(_m, 'You made this? The rendang? Mak, did you let them stir the rendang?'),
      Line(_c, 'Is that onde-onde? Can I have one? Just one? Please?'),
      Line(_n, 'After. Everybody wash hands. Cu, set out the table, please.'),
    ]),
    CookBeat(
      'feast',
      MoveSpec(
        kind: MoveKind.plate,
        instruction: 'Set out the feast on the long table.',
        food: FoodId.feast,
        items: [FoodId.rendang, FoodId.nasiLemak, FoodId.roti, FoodId.ondeOnde, FoodId.miloAis],
      ),
    ),
    TalkBeat([
      Line(_x, 'Everybody squeezes around the table. Elbows bump. Someone spills the Milo. Nobody minds.'),
      Line(_a, 'Before we eat… this rendang. Taste it, everyone. Who made this?'),
      Line(_m, 'It tastes exactly like yours, Mak.'),
      Line(_n, 'No. It tastes like theirs now.'),
      Line(_x, 'After dinner, Nenek brings out the old recipe book with its soft, worn cover. She writes something on the first page, then puts it in your hands.'),
      Line(_n, 'This is yours now, cu. Read the last page later, okay?'),
    ]),
    PlateUpBeat(FoodId.feast, 'Keep stirring, even when you are tired. That is what makes it good. — Nenek'),
  ],
);
