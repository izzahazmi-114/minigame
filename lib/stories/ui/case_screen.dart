import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../services/sound.dart';
import '../engine/case_data.dart';
import '../engine/story_runner.dart';
import '../puzzles/puzzle_screen.dart';
import '../scene/room_game.dart';
import 'accusation_screen.dart';
import 'dialogue_box.dart';
import 'notebook_sheet.dart';
import 'scare_overlay.dart';
import 'story_theme.dart';

/// Plays a case: shows the room or dialogue for the current step and opens
/// puzzles, scares and the accusation when the story reaches them.
class CaseScreen extends StatefulWidget {
  const CaseScreen({super.key, required this.runner});

  final StoryRunner runner;

  @override
  State<CaseScreen> createState() => CaseScreenState();
}

class CaseScreenState extends State<CaseScreen> {
  StoryRunner get runner => widget.runner;

  int _line = 0;
  String? _message;
  Evidence? _found;
  RoomGame? _game;
  String? _gameKey;

  /// The step a puzzle, scare or accusation was opened for, so it opens once.
  StoryStep? _openedFor;
  bool _busy = false;

  int _chapterShown = -1;
  bool _chapterCard = false;
  Timer? _cardTimer;

  @override
  void initState() {
    super.initState();
    runner.addListener(_changed);
    Sound.loop(Sfx.rain, volume: 0.35);
    _showChapterCard();
    WidgetsBinding.instance.addPostFrameCallback((_) => _auto());
  }

  @override
  void dispose() {
    runner.removeListener(_changed);
    _cardTimer?.cancel();
    Sound.stopLoops();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    if (runner.progress.chapter != _chapterShown) _showChapterCard();
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _auto());
  }

  void _showChapterCard() {
    _chapterShown = runner.progress.chapter;
    _chapterCard = true;
    _cardTimer?.cancel();
    _cardTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _chapterCard = false);
    });
  }

  /// Opens whatever the current step needs, once.
  Future<void> _auto() async {
    if (!mounted || _busy || runner.finished) return;
    final s = runner.step;
    if (identical(s, _openedFor)) return;
    switch (s) {
      case PuzzleStep(:final puzzleId):
        _openedFor = s;
        await _openPuzzle(puzzleId);
      case ScareStep(:final scareId):
        _openedFor = s;
        final spec = runner.story.scares[scareId];
        if (spec != null && !runner.progress.scaresSeen.contains(scareId)) await _scare(spec);
        runner.markScareSeen(scareId);
        if (identical(runner.step, s)) runner.advance();
      case AccuseStep():
        _openedFor = s;
        await _accuse();
      default:
        break;
    }
  }

  void nextLine() {
    final s = runner.step;
    if (s is! DialogueStep) return;
    Sound.play(Sfx.paper, volume: 0.25);
    if (_line < s.lines.length - 1) {
      setState(() => _line++);
    } else {
      _line = 0;
      runner.advance();
    }
  }

  Future<void> handleInspect(Hotspot h) async {
    final r = runner.inspect(h.id);
    Sound.play(r.found != null ? Sfx.star : (r.locked ? Sfx.lock : Sfx.tap), volume: 0.5);
    setState(() {
      _message = r.text;
      _found = r.found;
    });
    final scare = r.scare;
    if (scare != null) await _scare(scare);
    final p = r.openPuzzle;
    if (p != null && mounted) await _openPuzzle(p);
  }

  void handleExit(RoomExit x) {
    if (!runner.openRooms.contains(x.toRoom)) {
      Sound.play(Sfx.lock, volume: 0.4);
      setState(() {
        _message = '${x.label}: not now. There is more to find here first.';
        _found = null;
      });
      return;
    }
    Sound.play(Sfx.creak, volume: 0.5);
    setState(() {
      _message = null;
      _found = null;
    });
    runner.enterRoom(x.toRoom);
  }

  Future<void> _openPuzzle(String id) async {
    final spec = runner.story.puzzles[id];
    if (spec == null) return;
    _busy = true;
    try {
      await openPuzzleScreen(context, runner, spec);
    } finally {
      _busy = false;
    }
    if (mounted) {
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) => _auto());
    }
  }

  Future<void> _scare(ScareSpec spec) async {
    _busy = true;
    try {
      await showScare(context, spec, loud: runner.progress.jumpScares);
    } finally {
      _busy = false;
    }
  }

  Future<void> _accuse() async {
    _busy = true;
    try {
      await openAccusation(context, runner);
    } finally {
      _busy = false;
    }
    // Solved: go straight back to the case list.
    if (mounted && runner.finished) {
      Navigator.of(context).maybePop();
    } else if (mounted) {
      setState(() {});
    }
  }

  RoomGame _roomFor(String roomId, {required bool interactive}) {
    final key = '$roomId/$interactive';
    if (_gameKey != key || _game == null) {
      _gameKey = key;
      _game = RoomGame(
        runner.story.room(roomId),
        onInspect: handleInspect,
        onExit: handleExit,
        inspected: runner.progress.inspected,
        interactive: interactive,
      );
    }
    return _game!;
  }

  void _menu(String choice) {
    switch (choice) {
      case 'scares':
        runner.setJumpScares(!runner.progress.jumpScares);
      case 'restart':
        _line = 0;
        _openedFor = null;
        runner.restart();
      case 'leave':
        Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = runner.step;
    final chapter = runner.chapter;
    final dialogue = s is DialogueStep ? s : null;
    final explore = s is ExploreStep ? s : null;
    final roomId = dialogue?.backdropRoom ?? (explore != null ? runner.currentRoom : null);
    final game = roomId == null ? null : _roomFor(roomId, interactive: explore != null);
    return Scaffold(
      backgroundColor: StoryColors.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (game != null) GameWidget<RoomGame>(key: ValueKey<String>(_gameKey!), game: game),
          if (dialogue != null) Container(color: const Color(0x88000000)),
          if (dialogue != null)
            DialogueBox(story: runner.story, lines: dialogue.lines, index: _line, onNext: nextLine),
          SafeArea(
            child: Column(
              children: [
                _topBar(chapter, explore),
                const Spacer(),
                if (explore != null && _message != null) _inspectCard(),
                if (s is AccuseStep && !_busy) _accuseButton(),
                if (s is PuzzleStep && !_busy) _puzzleButton(s.puzzleId),
              ],
            ),
          ),
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: _chapterCard ? 1 : 0,
              duration: const Duration(milliseconds: 600),
              child: Container(
                color: const Color(0xCC000000),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Chapter ${runner.progress.chapter + 1}', style: const TextStyle(color: StoryColors.ember, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 3)),
                    const SizedBox(height: 8),
                    Text(chapter.title, style: const TextStyle(color: StoryColors.bone, fontSize: 34, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(Chapter chapter, ExploreStep? explore) {
    final room = explore != null ? runner.story.room(runner.currentRoom).name : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Row(
        children: [
          IconButton(onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back, color: Colors.white70)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(room ?? chapter.title, style: const TextStyle(color: StoryColors.bone, fontWeight: FontWeight.w900, fontSize: 16)),
                if (explore?.objective != null)
                  Text(explore!.objective!, style: const TextStyle(color: StoryColors.ember, fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          IconButton(
            key: const Key('notebook'),
            onPressed: () => NotebookSheet.show(context, runner),
            icon: const Icon(Icons.menu_book, color: StoryColors.bone),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white70),
            color: StoryColors.panel,
            onSelected: _menu,
            itemBuilder: (_) => [
              PopupMenuItem(value: 'scares', child: Text(runner.progress.jumpScares ? 'Jump scares: on' : 'Jump scares: off', style: const TextStyle(color: StoryColors.bone))),
              const PopupMenuItem(value: 'restart', child: Text('Restart case', style: TextStyle(color: StoryColors.bone))),
              const PopupMenuItem(value: 'leave', child: Text('Back to cases', style: TextStyle(color: StoryColors.bone))),
            ],
          ),
        ],
      ),
    );
  }

  /// Shown at the accusation step when the accusation screen is closed:
  /// reopens it, or shows the case is solved.
  Widget _accuseButton() => Padding(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
    child: SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        key: const Key('make_accusation'),
        style: FilledButton.styleFrom(backgroundColor: StoryColors.blood, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
        onPressed: runner.finished ? () => Navigator.of(context).maybePop() : _accuse,
        child: Text(runner.finished ? 'Case closed. Back to cases' : 'Make your accusation', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: StoryColors.bone)),
      ),
    ),
  );

  /// Shown when a story puzzle was closed without being solved.
  Widget _puzzleButton(String id) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
    child: SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        key: const Key('open_puzzle'),
        style: FilledButton.styleFrom(backgroundColor: StoryColors.blood, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
        onPressed: () => _openPuzzle(id),
        child: Text('Back to: ${runner.story.puzzles[id]?.title ?? 'the puzzle'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: StoryColors.bone)),
      ),
    ),
  );

  Widget _inspectCard() {
    final found = _found;
    return GestureDetector(
      onTap: () => setState(() {
        _message = null;
        _found = null;
      }),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 22),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xEE120A0C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: (found != null ? StoryColors.ember : Colors.white24).withValues(alpha: 0.7)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_message!, style: const TextStyle(color: StoryColors.bone, fontSize: 16, height: 1.35)),
            if (found != null) ...[
              const SizedBox(height: 8),
              Text('📓 Added to notebook: ${found.name}', style: const TextStyle(color: StoryColors.ember, fontWeight: FontWeight.w800)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Opens [spec]'s puzzle full screen.
Future<void> openPuzzleScreen(BuildContext context, StoryRunner runner, PuzzleSpec spec) async {
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PuzzleScreen(spec: spec, runner: runner)));
}
