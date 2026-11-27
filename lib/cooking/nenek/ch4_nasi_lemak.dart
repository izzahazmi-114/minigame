import '../engine/cook_data.dart';

const _n = Speaker.nenek;
const _x = Speaker.narrator;

/// Chapter 4: the dish that paid for Mama's school.
const chapterNasiLemak = CookChapter(
  id: 'nasi_lemak',
  title: 'Nasi Lemak',
  dish: FoodId.nasiLemak,
  beats: [
    TalkBeat([
      Line(_x, 'It\'s still dark outside. The roosters haven\'t even started. Nenek gently shakes your shoulder.'),
      Line(_n, 'Bangun, cu. Nasi lemak is a morning dish. We start early, like the old days.'),
      Line(_n, 'This one has many parts: rice, sambal, ikan bilis, egg, cucumber. One by one, okay?'),
      Line(_n, 'First, wash the rice. Swirl it round in the water.'),
    ]),
    CookBeat('wash', MoveSpec(kind: MoveKind.stir, instruction: 'Swirl the rice in the water to wash it.', food: FoodId.rice, seconds: 10)),
    CookBeat(
      'drain',
      MoveSpec(
        kind: MoveKind.pour,
        instruction: 'Pour off the cloudy water, slowly, to the line.',
        food: FoodId.hotWater,
        target: 0.5,
        failLine: 'The rice went down the drain too! Hahaha. Fresh rice, cu.',
      ),
    ),
    CookBeat('pandan', MoveSpec(kind: MoveKind.tie, instruction: 'Tie a pandan leaf into a knot. It makes the rice smell lovely.', food: FoodId.pandanLeaf)),
    CookBeat(
      'santan',
      MoveSpec(
        kind: MoveKind.pour,
        instruction: 'Pour in the santan, up to the line.',
        food: FoodId.santan,
        target: 0.6,
        failLine: 'Too much santan! The rice will be soup. Again, slowly.',
      ),
    ),
    CookBeat(
      'cook',
      MoveSpec(
        kind: MoveKind.stir,
        instruction: 'Let it cook. Keep stirring so the bottom doesn\'t stick!',
        food: FoodId.santan,
        heat: true,
        seconds: 20,
        failLine: 'Smell that? The bottom is burnt. Never mind, Nenek did that a hundred times. Again!',
      ),
    ),
    CookBeat('slice_chilli', MoveSpec(kind: MoveKind.slice, instruction: 'Slice the shallots and chillies for the sambal.', food: FoodId.chilli, count: 5)),
    CookBeat(
      'pound',
      MoveSpec(
        kind: MoveKind.pound,
        instruction: 'Pound the sambal in the lesung. Steady, like a heartbeat.',
        food: FoodId.sambal,
        failLine: 'Sambal on your face! Hahaha! Not so fast, cu. Steady, steady.',
      ),
    ),
    MemoryBeat('Nasi lemak at the school gate', [
      Line(_n, 'When your Mama was small, we didn\'t have much money.'),
      Line(_n, 'So every morning at four, Nenek woke up and made fifty packets of nasi lemak.'),
      Line(_n, 'I sold them at the school gate before the bell. Fifty sen each.'),
      Line(_n, 'Every packet paid for a little bit of her school. Books, uniform, fees.'),
      Line(_n, 'Now she is a teacher herself. Fifty sen at a time, cu.'),
    ], 'school_gate'),
    CookBeat(
      'ikan_bilis',
      MoveSpec(
        kind: MoveKind.fryFlip,
        instruction: 'Fry the ikan bilis until golden and crispy. Flick them out when they\'re ready.',
        food: FoodId.ikanBilis,
        count: 1,
        failLine: 'Black like charcoal! Aiyo. More ikan bilis, cu, watch the colour.',
      ),
    ),
    CookBeat('cucumber', MoveSpec(kind: MoveKind.slice, instruction: 'Slice the cucumber.', food: FoodId.cucumber, count: 6)),
    CookBeat('egg', MoveSpec(kind: MoveKind.slice, instruction: 'Cut the boiled egg in half.', food: FoodId.egg, count: 1)),
    CookBeat(
      'arrange',
      MoveSpec(
        kind: MoveKind.plate,
        instruction: 'Put everything on the banana leaf.',
        food: FoodId.nasiLemak,
        items: [FoodId.rice, FoodId.sambal, FoodId.ikanBilis, FoodId.egg, FoodId.cucumber],
      ),
    ),
    CookBeat('wrap', MoveSpec(kind: MoveKind.fold, instruction: 'Wrap it up tight in the banana leaf.', food: FoodId.bananaLeaf)),
    PlateUpBeat(FoodId.nasiLemak, 'Wrap it tight, like a hug. Every packet is a little bit of love. — Nenek'),
  ],
);
