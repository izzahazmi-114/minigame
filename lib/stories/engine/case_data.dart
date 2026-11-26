import 'dart:math' show max;
import 'dart:ui' show Color, Rect;

import '../../services/sound.dart' show Sfx;
import 'phone_data.dart';

/// One line of story text. [speaker] is a suspect id, 'aziz' (the player),
/// another named character, or null for narration.
class Line {
  const Line(this.text, {this.speaker});
  final String? speaker;
  final String text;
}

class Suspect {
  const Suspect({required this.id, required this.name, required this.role, required this.profile, required this.color});
  final String id;
  final String name;
  final String role;
  final String profile;
  final Color color;
}

/// Items are things you pick up, facts are things you work out, lies are
/// statements you caught out.
enum EvidenceKind { item, fact, lie }

class Evidence {
  const Evidence({required this.id, required this.name, required this.description, this.kind = EvidenceKind.item, this.about = const []});
  final String id;
  final String name;
  final String description;
  final EvidenceKind kind;

  /// Suspect ids this evidence is about (for the notebook, and to reopen a
  /// silenced suspect's chat).
  final List<String> about;
}

/// How a room is searched: in the dark with a torch, or lit, with a
/// magnifying glass.
enum SearchTool { torch, lens }

/// Something in a room you can inspect. Areas are in world units with the
/// room centred on (0, 0) in a 420×760 view.
class Hotspot {
  const Hotspot({
    required this.id,
    required this.area,
    required this.text,
    this.evidenceId,
    this.puzzleId,
    this.scareId,
    this.requires,
    this.lockedText,
    this.onlyIf,
  });
  final String id;
  final Rect area;
  final String text;
  final String? evidenceId;
  final String? puzzleId;
  final String? scareId;

  /// An evidence or puzzle id that must be done before this works.
  final String? requires;
  final String? lockedText;

  /// When set, the hotspot only exists while this is met.
  final Need? onlyIf;
}

class RoomExit {
  const RoomExit({required this.toRoom, required this.area, required this.label});
  final String toRoom;
  final Rect area;
  final String label;
}

class Room {
  const Room({required this.id, required this.name, required this.art, this.hotspots = const [], this.exits = const [], this.darkness = 0.82, this.searchTool = SearchTool.torch});
  final String id;
  final String name;

  /// The id of the painter that draws this room.
  final String art;
  final List<Hotspot> hotspots;
  final List<RoomExit> exits;

  /// 0 = fully lit, 1 = pitch black outside the torch.
  final double darkness;
  final SearchTool searchTool;
}

sealed class StoryStep {
  const StoryStep();
}

class DialogueStep extends StoryStep {
  const DialogueStep(this.lines, {this.backdropRoom});
  final List<Line> lines;
  final String? backdropRoom;
}

/// One thing the player can say in a [ChoiceStep]. Picking it sets [flag].
class ChoiceOption {
  const ChoiceOption(this.text, {required this.flag, this.reply = const []});
  final String text;
  final String flag;

  /// What is said back, played before the story moves on.
  final List<Line> reply;
}

/// A line of dialogue that ends with 2-3 things to say. It looks like
/// ordinary dialogue; picking an option sets a story flag.
class ChoiceStep extends StoryStep {
  const ChoiceStep(this.lines, {required this.options, this.backdropRoom, this.decidesPath = false, this.replayLabel});
  final List<Line> lines;
  final List<ChoiceOption> options;
  final String? backdropRoom;

  /// Whether this choice sends the story down a different path.
  final bool decidesPath;

  /// What a replay of this choice is called.
  final String? replayLabel;
}

/// A step that only happens while [need] is met; otherwise it is skipped.
class OnlyIf extends StoryStep {
  const OnlyIf(this.need, this.step);
  final Need need;
  final StoryStep step;
}

/// Free exploring. Ends once every goal (evidence or puzzle id) is done.
class ExploreStep extends StoryStep {
  const ExploreStep({required this.rooms, required this.startRoom, required this.goals, this.objective});
  final List<String> rooms;
  final String startRoom;
  final Set<String> goals;
  final String? objective;
}

class PuzzleStep extends StoryStep {
  const PuzzleStep(this.puzzleId);
  final String puzzleId;
}

class ScareStep extends StoryStep {
  const ScareStep(this.scareId);
  final String scareId;
}

class AccuseStep extends StoryStep {
  const AccuseStep();
}

class Chapter {
  const Chapter({required this.id, required this.title, required this.recap, required this.steps, this.timeLabel, this.onlyIf, this.number});
  final String id;
  final String title;
  final String recap;
  final List<StoryStep> steps;

  /// Shown under the chapter title, for example "1:00 am".
  final String? timeLabel;

  /// When set, the chapter is only on the path while this is met.
  final Need? onlyIf;

  /// The chapter number shown to the player; null means its index + 1.
  /// Two branch chapters can share a number.
  final int? number;
}

enum PuzzleType { switches, match, codeLock, cipher, logicGrid, present, soundSearch, jigsaw, spotDiff, roomSearch, phoneUnlock, fingerprint, evidenceBoard, logReader, timetable, hide, callTagger }

class PuzzleSpec {
  const PuzzleSpec({
    required this.id,
    required this.title,
    required this.intro,
    required this.type,
    required this.config,
    required this.hints,
    this.rewards = const [],
  });
  final String id;
  final String title;
  final String intro;
  final PuzzleType type;

  /// The type's own config object (for example a SwitchesConfig).
  final Object? config;

  /// Exactly three: a nudge, a stronger hint, then nearly the answer.
  final List<String> hints;

  /// Evidence ids given when solved.
  final List<String> rewards;
}

enum ScareKind { face, figure, drop, whisper, phoneBuzz, deleting, cctvFigure, lightsOut, note, footsteps }

class ScareSpec {
  const ScareSpec({required this.id, required this.kind, required this.quietText, this.caption});
  final String id;
  final ScareKind kind;

  /// Shown instead of the shock when jump scares are off.
  final String quietText;

  /// Words drawn on the shock itself (the note's message), if it has any.
  final String? caption;
}

enum AccuseSlot { motive, means, opportunity, ghost }

class Accusation {
  const Accusation({
    required this.killerId,
    required this.accepted,
    required this.wrongSuspect,
    required this.weakEvidence,
    required this.confession,
    required this.epilogue,
    this.second,
    this.acceptedIf = const {},
    this.slotTitlesIf = const {},
    this.confessionIf = const {},
    this.epilogueIf = const {},
    this.badEnding,
    this.badEndingBack = 'Go back',
    this.otherPathLine,
  });
  final String killerId;

  /// For each slot, the evidence ids that prove it.
  final Map<AccuseSlot, Set<String>> accepted;

  /// What each innocent suspect says when wrongly accused.
  final Map<String, List<Line>> wrongSuspect;
  final List<Line> weakEvidence;
  final List<Line> confession;
  final List<Line> epilogue;

  /// A second question to answer, such as who framed the killer.
  final AccusePart? second;

  /// Path flags (this and the maps below) are expected to be mutually
  /// exclusive; if several are set, the first in map order wins.

  /// While the flag is set, each slot listed replaces the base evidence set.
  final Map<String, Map<AccuseSlot, Set<String>>> acceptedIf;

  /// While the flag is set, each slot listed gets this title.
  final Map<String, Map<AccuseSlot, String>> slotTitlesIf;

  /// Used in place of [confession] and [epilogue] while the flag is set.
  final Map<String, List<Line>> confessionIf;
  final Map<String, List<Line>> epilogueIf;

  /// Played when either suspect is wrong, if the case has one.
  final List<Line>? badEnding;

  /// The label of the button that follows the bad ending.
  final String badEndingBack;

  /// Shown on the result card after a good ending while another path is
  /// still unsolved.
  final String? otherPathLine;
}

/// The evidence each slot accepts for a path with these [flags]: the first
/// [Accusation.acceptedIf] flag (in map order) that is set replaces the
/// slots it lists in the base set.
Map<AccuseSlot, Set<String>> acceptedFor(Accusation a, Set<String> flags) {
  for (final f in a.acceptedIf.keys) {
    if (flags.contains(f)) return {...a.accepted, ...a.acceptedIf[f]!};
  }
  return a.accepted;
}

/// The second half of an accusation. Its slots are the keys of [accepted].
class AccusePart {
  const AccusePart({
    required this.question,
    required this.culpritId,
    required this.accepted,
    required this.slotTitles,
    this.slotPrompts = const {},
    this.wrongSuspect = const {},
  });
  final String question;
  final String culpritId;
  final Map<AccuseSlot, Set<String>> accepted;
  final Map<AccuseSlot, String> slotTitles;
  final Map<AccuseSlot, String> slotPrompts;

  /// What each wrongly named suspect says.
  final Map<String, List<Line>> wrongSuspect;
}

const Map<AccuseSlot, String> defaultSlotTitles = {
  AccuseSlot.motive: 'Motive',
  AccuseSlot.means: 'Means',
  AccuseSlot.opportunity: 'Opportunity',
  AccuseSlot.ghost: 'The Ghost Explained',
};

const Map<AccuseSlot, String> defaultSlotPrompts = {
  AccuseSlot.motive: 'Why did they do it?',
  AccuseSlot.means: 'How did they do it?',
  AccuseSlot.opportunity: 'How could they be there?',
  AccuseSlot.ghost: 'How was the pontianak faked?',
};

class StoryCase {
  const StoryCase({
    required this.id,
    required this.title,
    required this.tagline,
    required this.suspects,
    required this.evidence,
    required this.rooms,
    required this.chapters,
    required this.puzzles,
    required this.scares,
    required this.accusation,
    this.contentWarning = 'Contains murder, horror themes and jump scares.',
    this.shockLabel = 'Jump scares',
    this.accuseQuestion = 'Who did it?',
    this.accuseSlotTitles = defaultSlotTitles,
    this.accuseSlotPrompts = defaultSlotPrompts,
    this.phone,
    this.ambience = Sfx.rain,
    this.extraSpeakers = const {},
    this.accent = const Color(0xFFE05A47),
    this.silencedLine = 'Talk to my lawyer, Inspector.',
    this.notebookOngoing = 'The night has only begun.',
    this._coverRoom,
    this._coverColor,
  });
  final String id;
  final String title;
  final String tagline;

  final String? _coverRoom;
  final Color? _coverColor;

  /// The room shown in the case's Polaroid on the home screen.
  String get coverRoom => _coverRoom ?? rooms.first.id;

  /// The paper colour of the case's folder on the home screen.
  Color get coverColor => _coverColor ?? Color.lerp(accent, const Color(0xFFF2E8D8), 0.6)!;

  /// What a suspect who has stopped replying says in their chat.
  final String silencedLine;

  /// The notebook's note before any chapter is finished.
  final String notebookOngoing;

  /// The case's highlight colour (door chips and the like).
  final Color accent;
  final List<Suspect> suspects;
  final List<Evidence> evidence;
  final List<Room> rooms;
  final List<Chapter> chapters;
  final Map<String, PuzzleSpec> puzzles;
  final Map<String, ScareSpec> scares;
  final Accusation accusation;
  final String contentWarning;

  /// The name of the switch that turns shocks off ("Jump scares").
  final String shockLabel;

  /// The heading of the accusation screen.
  final String accuseQuestion;
  final Map<AccuseSlot, String> accuseSlotTitles;
  final Map<AccuseSlot, String> accuseSlotPrompts;

  /// The detective's phone, for cases that have one.
  final PhoneSetup? phone;

  /// The looping background sound while the case is open.
  final Sfx ambience;

  /// Names and colours for speakers who aren't suspects (the detective,
  /// the victim's family, helpers).
  final Map<String, (String, Color)> extraSpeakers;

  /// The number shown for the chapter at [index].
  int shownNumber(int index) => chapters[index].number ?? index + 1;

  /// The highest shown chapter number.
  int get chapterTotal => [for (var i = 0; i < chapters.length; i++) shownNumber(i)].fold(0, max);

  Room room(String id) => rooms.firstWhere((r) => r.id == id);
  Evidence ev(String id) => evidence.firstWhere((e) => e.id == id);
  Suspect suspect(String id) => suspects.firstWhere((s) => s.id == id);

  StoryCase copyWith({
    List<Suspect>? suspects,
    List<Evidence>? evidence,
    List<Room>? rooms,
    List<Chapter>? chapters,
    Map<String, PuzzleSpec>? puzzles,
    Map<String, ScareSpec>? scares,
    Accusation? accusation,
    String? contentWarning,
    String? shockLabel,
    PhoneSetup? phone,
    String? silencedLine,
    String? notebookOngoing,
  }) => StoryCase(
    id: id,
    title: title,
    tagline: tagline,
    suspects: suspects ?? this.suspects,
    evidence: evidence ?? this.evidence,
    rooms: rooms ?? this.rooms,
    chapters: chapters ?? this.chapters,
    puzzles: puzzles ?? this.puzzles,
    scares: scares ?? this.scares,
    accusation: accusation ?? this.accusation,
    contentWarning: contentWarning ?? this.contentWarning,
    shockLabel: shockLabel ?? this.shockLabel,
    accuseQuestion: accuseQuestion,
    accuseSlotTitles: accuseSlotTitles,
    accuseSlotPrompts: accuseSlotPrompts,
    phone: phone ?? this.phone,
    ambience: ambience,
    extraSpeakers: extraSpeakers,
    accent: accent,
    silencedLine: silencedLine ?? this.silencedLine,
    notebookOngoing: notebookOngoing ?? this.notebookOngoing,
    coverRoom: _coverRoom,
    coverColor: _coverColor,
  );
}
