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
import 'exit_chips.dart';
import 'notebook_sheet.dart';
import 'phone/phone_screen.dart';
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

  /// The chosen option's reply while it plays, after a [ChoiceStep].
  List<Line>? _reply;
  String? _message;
  Evidence? _found;
  RoomGame? _game;
  String? _gameKey;

  /// The step a puzzle, scare or accusation was opened for, so it opens once.
  StoryStep? _openedFor;
  bool _busy = false;

  int _chapterShown = -1;

  /// Unread phone messages last time we looked, to spot new ones.
  int _lastUnread = 0;
  String? _toast;
  Timer? _toastTimer;
  bool _chapterCard = false;
  Timer? _cardTimer;

  @override
  void initState() {
    super.initState();
    runner.addListener(_changed);
    _lastUnread = runner.unreadTotal;
    Sound.loop(runner.story.ambience, volume: 0.35);
    _showChapterCard();
    WidgetsBinding.instance.addPostFrameCallback((_) => _auto());
  }

  @override
  void dispose() {
    runner.removeListener(_changed);
    _cardTimer?.cancel();
    _toastTimer?.cancel();
    Sound.stopLoops();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    _checkNewMessages();
    if (runner.progress.chapter != _chapterShown) _showChapterCard();
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _auto());
  }

  /// Pops a short "New message" toast when one arrives while you're on
  /// this screen. If another screen is on top, the badge shows it later.
  void _checkNewMessages() {
    final unread = runner.unreadTotal;
    final arrived = unread > _lastUnread;
    _lastUnread = unread;
    if (!arrived || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final last = runner.progress.chatLog.lastWhere(
      (e) => e.startsWith('m:'),
      orElse: () => '',
    );
    final from = last.isEmpty
        ? null
        : runner
              .contact(runner.message(last.substring(2))?.contactId ?? '')
              ?.name;
    Sound.play(Sfx.msgPing, volume: 0.6);
    _toast = 'New message from ${from ?? 'someone'}';
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _toast = null);
    });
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
        if (spec != null && !runner.progress.scaresSeen.contains(scareId)) {
          await _scare(spec);
        }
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
    final lines = _reply ?? switch (s) {
      DialogueStep(:final lines) || ChoiceStep(:final lines) => lines,
      _ => null,
    };
    if (lines == null) return;
    // The last line of a choice waits for the player to pick a reply.
    if (_reply == null && s is ChoiceStep && _line >= lines.length - 1) return;
    Sound.play(Sfx.paper, volume: 0.25);
    if (_line < lines.length - 1) {
      setState(() => _line++);
    } else {
      _line = 0;
      _reply = null;
      runner.advance();
    }
  }

  void _pick(int option) {
    if (_reply != null || runner.step is! ChoiceStep) return;
    Sound.play(Sfx.paper, volume: 0.25);
    final reply = runner.choose(option);
    if (reply.isEmpty) {
      _line = 0;
      runner.advance();
    } else {
      setState(() {
        _reply = reply;
        _line = 0;
      });
    }
  }

  Future<void> handleInspect(Hotspot h) async {
    final r = runner.inspect(h.id);
    Sound.play(
      r.found != null ? Sfx.star : (r.locked ? Sfx.lock : Sfx.tap),
      volume: 0.5,
    );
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
        hotspotShown: runner.hotspotShown,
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
        _reply = null;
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
    final (List<Line>? dialogueLines, String? backdrop) = switch (s) {
      DialogueStep(:final lines, :final backdropRoom) => (lines, backdropRoom),
      ChoiceStep(:final lines, :final backdropRoom) => (_reply ?? lines, backdropRoom),
      _ => (null, null),
    };
    final choice = s is ChoiceStep && _reply == null ? s : null;
    final explore = s is ExploreStep ? s : null;
    final roomId =
        backdrop ?? (explore != null ? runner.currentRoom : null);
    final game = roomId == null
        ? null
        : _roomFor(roomId, interactive: explore != null);
    return Scaffold(
      backgroundColor: StoryColors.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (game != null)
            GameWidget<RoomGame>(key: ValueKey<String>(_gameKey!), game: game),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 220,
            child: const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xB3000000)],
                  ),
                ),
              ),
            ),
          ),
          if (dialogueLines != null) Container(color: const Color(0x88000000)),
          if (dialogueLines != null)
            DialogueBox(
              story: runner.story,
              lines: dialogueLines,
              index: _line,
              onNext: nextLine,
              replies: [if (choice != null) for (final o in choice.options) o.text],
              onReply: _pick,
            ),
          SafeArea(
            top: false,
            child: Column(
              children: [
                _topBar(chapter, explore),
                const Spacer(),
                if (explore != null)
                  ExitChips(
                    room: runner.story.room(runner.currentRoom),
                    openRooms: runner.openRooms.toSet(),
                    accent: runner.story.accent,
                    onTap: handleExit,
                  ),
                if (explore != null && _message != null) _inspectCard(),
                if (s is AccuseStep && !_busy) _accuseButton(),
                if (s is PuzzleStep && !_busy) _puzzleButton(s.puzzleId),
              ],
            ),
          ),
          if (_toast != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              left: 24,
              right: 24,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xEE1E2029),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.chat_bubble,
                          color: Color(0xFF2F6FED),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _toast!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: _chapterCard ? 1 : 0,
              duration: const Duration(milliseconds: 600),
              child: Container(
                key: const Key('chapter_card'),
                color: const Color(0xCC000000),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Chapter ${runner.chapterNumber}',
                      style: const TextStyle(
                        color: StoryColors.ember,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: MediaQuery.sizeOf(context).width - 32,
                        child: Text(
                          chapter.title,
                          key: const Key('chapter_title'),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(
                            color: StoryColors.bone,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    if (chapter.timeLabel != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        chapter.timeLabel!,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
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
    final room = explore != null
        ? runner.story.room(runner.currentRoom).name
        : null;
    return DecoratedBox(
      key: const Key('top_bar'),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xE6000000), Color(0x00000000)],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          4,
          MediaQuery.of(context).padding.top + 4,
          4,
          12,
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back, color: Colors.white70),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => NotebookSheet.show(context, runner),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room ?? chapter.title,
                      key: const Key('top_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: StoryColors.bone,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    if (explore?.objective != null)
                      Text(
                        explore!.objective!,
                        key: const Key('top_objective'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: StoryColors.ember,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (runner.story.phone != null)
              Badge(
                key: const Key('phone_badge'),
                isLabelVisible: runner.unreadTotal > 0,
                label: Text('${runner.unreadTotal}'),
                offset: const Offset(-4, 4),
                child: IconButton(
                  key: const Key('phone_button'),
                  onPressed: () async {
                    await openPhone(context, runner);
                    if (mounted) {
                      setState(() => _lastUnread = runner.unreadTotal);
                    }
                  },
                  icon: const Icon(Icons.smartphone, color: StoryColors.bone),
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
                PopupMenuItem(
                  value: 'scares',
                  child: Text(
                    runner.progress.jumpScares
                        ? 'Jump scares: on'
                        : 'Jump scares: off',
                    style: const TextStyle(color: StoryColors.bone),
                  ),
                ),
                const PopupMenuItem(
                  value: 'restart',
                  child: Text(
                    'Restart case',
                    style: TextStyle(color: StoryColors.bone),
                  ),
                ),
                const PopupMenuItem(
                  value: 'leave',
                  child: Text(
                    'Back to cases',
                    style: TextStyle(color: StoryColors.bone),
                  ),
                ),
              ],
            ),
          ],
        ),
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
        style: FilledButton.styleFrom(
          backgroundColor: StoryColors.blood,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        onPressed: runner.finished
            ? () => Navigator.of(context).maybePop()
            : _accuse,
        child: Text(
          runner.finished
              ? 'Case closed. Back to cases'
              : 'Make your accusation',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: StoryColors.bone,
          ),
        ),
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
        style: FilledButton.styleFrom(
          backgroundColor: StoryColors.blood,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        onPressed: () => _openPuzzle(id),
        child: Text(
          'Back to: ${runner.story.puzzles[id]?.title ?? 'the puzzle'}',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: StoryColors.bone,
          ),
        ),
      ),
    ),
  );

  Widget _inspectCard() {
    final found = _found;
    final maxH = 0.40 * MediaQuery.sizeOf(context).height;
    return GestureDetector(
      onTap: () => setState(() {
        _message = null;
        _found = null;
      }),
      child: ConstrainedBox(
        key: const Key('inspect_card'),
        constraints: BoxConstraints(maxHeight: maxH),
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 22),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xEE120A0C),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: (found != null ? StoryColors.ember : Colors.white24)
                  .withValues(alpha: 0.7),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _message!,
                  style: const TextStyle(
                    color: StoryColors.bone,
                    fontSize: 16,
                    height: 1.35,
                  ),
                ),
                if (found != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '📓 Added to notebook: ${found.name}',
                    style: const TextStyle(
                      color: StoryColors.ember,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens [spec]'s puzzle full screen.
Future<void> openPuzzleScreen(
  BuildContext context,
  StoryRunner runner,
  PuzzleSpec spec,
) async {
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PuzzleScreen(spec: spec, runner: runner),
    ),
  );
}
