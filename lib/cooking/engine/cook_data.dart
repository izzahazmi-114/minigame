import 'dart:ui';

/// The hand moves a cooking step can use.
enum MoveKind { slice, pound, stir, pour, scoop, knead, rollBalls, spread, fryFlip, floatScoop, fold, tie, plate }

/// Who is talking.
enum Speaker { nenek, atuk, mama, cousin, narrator }

/// Every ingredient, tool and dish a step can show.
enum FoodId {
  milo,
  hotWater,
  condensedMilk,
  ice,
  glass,
  miloAis,
  pandanDough,
  gulaMelaka,
  coconut,
  ondeOnde,
  rotiDough,
  roti,
  dhal,
  rice,
  pandanLeaf,
  santan,
  shallot,
  chilli,
  sambal,
  ikanBilis,
  cucumber,
  egg,
  bananaLeaf,
  nasiLemak,
  lemongrass,
  ginger,
  rempah,
  rendang,
  feast,
}

class Line {
  const Line(this.speaker, this.text);

  final Speaker speaker;
  final String text;
}

/// How one cooking step is set up.
///
/// [count] means, per move: slices for slice, balls for rollBalls, pieces
/// for floatScoop, folds for knead, sides for fryFlip, and items for plate.
class MoveSpec {
  const MoveSpec({
    required this.kind,
    required this.instruction,
    required this.food,
    this.count = 1,
    this.target = 0.8,
    this.heat = false,
    this.seconds = 20,
    this.items = const [],
    this.failLine = 'Aiyo, never mind, cu. Again!',
  });

  final MoveKind kind;

  /// What Nenek says to do, shown at the top of the step.
  final String instruction;
  final FoodId food;
  final int count;

  /// Where to stop, from 0 to 1 (a fill line, an amount).
  final double target;

  /// For stirring: whether the bottom can burn.
  final bool heat;
  final double seconds;

  /// Extra foods, such as what goes on a plate.
  final List<FoodId> items;

  /// What Nenek says when the step has to be done again.
  final String failLine;

  /// Whether this step has a real failure that means redoing it.
  bool get canFail => switch (kind) {
    MoveKind.pound || MoveKind.pour || MoveKind.spread || MoveKind.fryFlip || MoveKind.floatScoop => true,
    MoveKind.stir => heat,
    _ => false,
  };
}

/// One moment in a chapter.
sealed class Beat {
  const Beat();
}

class TalkBeat extends Beat {
  const TalkBeat(this.lines);

  final List<Line> lines;
}

/// A "remember when…" scene, drawn by the story's [MemoryPainter].
class MemoryBeat extends Beat {
  const MemoryBeat(this.title, this.lines, this.sceneId);

  final String title;
  final List<Line> lines;
  final String sceneId;
}

class CookBeat extends Beat {
  const CookBeat(this.id, this.spec);

  /// Unique in its chapter; grades are saved under it.
  final String id;
  final MoveSpec spec;
}

/// The finished dish, its stars and Nenek's note for the recipe book.
class PlateUpBeat extends Beat {
  const PlateUpBeat(this.dish, this.note);

  final FoodId dish;
  final String note;
}

class CookChapter {
  const CookChapter({required this.id, required this.title, required this.dish, required this.beats});

  final String id;
  final String title;
  final FoodId dish;
  final List<Beat> beats;

  List<CookBeat> get steps => beats.whereType<CookBeat>().toList();
}

typedef MemoryPainter = void Function(Canvas canvas, Size size, String sceneId);

class CookStory {
  const CookStory({required this.id, required this.title, required this.chapters, required this.closingNote, required this.paintMemory});

  final String id;
  final String title;
  final List<CookChapter> chapters;

  /// Nenek's letter on the book's last page, shown once every dish is done.
  final String closingNote;
  final MemoryPainter paintMemory;
}
