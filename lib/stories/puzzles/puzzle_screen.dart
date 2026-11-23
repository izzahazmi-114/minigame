import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../services/sound.dart';
import '../engine/case_data.dart';
import '../engine/story_runner.dart';
import '../ui/story_theme.dart';
import 'story_puzzle.dart';

/// A puzzle full screen: title and intro, the puzzle itself, a Hint button
/// (three hints) and Exit.
class PuzzleScreen extends StatefulWidget {
  const PuzzleScreen({super.key, required this.spec, required this.runner, this.game});

  final PuzzleSpec spec;
  final StoryRunner runner;

  /// Built from [spec] when not given.
  final StoryPuzzleGame? game;

  @override
  State<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends State<PuzzleScreen> {
  late final StoryPuzzleGame _game = widget.game ?? buildPuzzle(widget.spec, widget.runner);
  String? _hint;
  bool _done = false;

  int get _used => widget.runner.hintsUsed(widget.spec.id);

  @override
  void initState() {
    super.initState();
    _game.solved.addListener(_onSolved);
    final used = _used;
    if (used > 0) _hint = widget.spec.hints[used - 1];
  }

  @override
  void dispose() {
    _game.solved.removeListener(_onSolved);
    super.dispose();
  }

  void _onSolved() {
    if (!_game.solved.value || _done) return;
    Sound.play(Sfx.success);
    setState(() => _done = true);
    Timer(const Duration(milliseconds: 1000), () {
      widget.runner.solvePuzzle(widget.spec.id);
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  void _useHint() {
    Sound.play(Sfx.paper, volume: 0.5);
    setState(() => _hint = widget.runner.useHint(widget.spec.id));
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    return Scaffold(
      backgroundColor: StoryColors.ink,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Row(
                  children: [
                    IconButton(key: const Key('exit'), onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.close, color: Colors.white70)),
                    Expanded(
                      child: Text(spec.title, style: const TextStyle(color: StoryColors.bone, fontSize: 20, fontWeight: FontWeight.w900)),
                    ),
                    TextButton.icon(
                      key: const Key('hint'),
                      onPressed: _done ? null : _useHint,
                      icon: const Icon(Icons.lightbulb_outline, color: Color(0xFFFFD27F)),
                      label: Text('Hint ($_used/${spec.hints.length})', style: const TextStyle(color: Color(0xFFFFD27F), fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                  child: Text(spec.intro, style: const TextStyle(color: Colors.white70, height: 1.35)),
                ),
                Expanded(child: GameWidget(game: _game)),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  child: _hint == null
                      ? const SizedBox(width: double.infinity)
                      : Container(
                          width: double.infinity,
                          margin: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0x22FFD27F),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0x66FFD27F)),
                          ),
                          child: Text(_hint!, style: const TextStyle(color: Color(0xFFFFE7B8), height: 1.35)),
                        ),
                ),
              ],
            ),
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: _done ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: Container(
                  color: const Color(0xAA000000),
                  alignment: Alignment.center,
                  child: const Text('Solved', style: TextStyle(color: StoryColors.bone, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 2)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
