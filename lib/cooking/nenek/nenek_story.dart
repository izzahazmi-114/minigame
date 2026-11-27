import '../engine/cook_data.dart';

/// Nenek's Recipe Book. (A one-chapter stand-in until the full story lands.)
CookStory buildNenekStory() => CookStory(
  id: 'nenek',
  title: "Nenek's Recipe Book",
  closingNote: 'For you, cu.',
  paintMemory: (canvas, size, id) {},
  chapters: const [
    CookChapter(
      id: 'milo',
      title: 'Milo Ais',
      dish: FoodId.miloAis,
      beats: [
        TalkBeat([Line(Speaker.nenek, 'Come, cu. Let Nenek show you.')]),
        CookBeat('scoop', MoveSpec(kind: MoveKind.scoop, instruction: 'Scoop the Milo into the glass.', food: FoodId.milo, target: 0.5)),
        PlateUpBeat(FoodId.miloAis, 'Sedap!'),
      ],
    ),
  ],
);
