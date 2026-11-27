import 'package:minigame/cooking/engine/cook_data.dart';
import 'package:minigame/cooking/engine/cook_progress.dart';

/// A tiny two-chapter story for engine and UI tests.
///   A: talk, cook a1 (can fail), cook a2, plate-up
///   B: cook b1, plate-up
CookStory fixtureStory() => CookStory(
  id: 'fixture',
  title: 'Fixture',
  closingNote: 'All done, cu.',
  paintMemory: (canvas, size, id) {},
  chapters: const [
    CookChapter(
      id: 'A',
      title: 'Chapter A',
      dish: FoodId.miloAis,
      beats: [
        TalkBeat([Line(Speaker.nenek, 'Come, cu.')]),
        CookBeat('a1', MoveSpec(kind: MoveKind.pour, instruction: 'Pour to the line.', food: FoodId.hotWater)),
        CookBeat('a2', MoveSpec(kind: MoveKind.scoop, instruction: 'Scoop the Milo.', food: FoodId.milo)),
        PlateUpBeat(FoodId.miloAis, 'Sedap!'),
      ],
    ),
    CookChapter(
      id: 'B',
      title: 'Chapter B',
      dish: FoodId.ondeOnde,
      beats: [
        CookBeat('b1', MoveSpec(kind: MoveKind.knead, instruction: 'Knead.', food: FoodId.pandanDough)),
        PlateUpBeat(FoodId.ondeOnde, 'Lovely.'),
      ],
    ),
  ],
);

/// Records saves instead of writing to the device.
class SaveSpy {
  int count = 0;
  Map<String, dynamic>? last;

  Future<void> call(CookProgress p) async {
    count++;
    last = p.toJson();
  }
}
