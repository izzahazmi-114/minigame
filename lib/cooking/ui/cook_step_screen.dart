import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../services/sound.dart';
import '../engine/cook_data.dart';
import '../engine/cook_runner.dart';
import '../engine/grading.dart';
import '../moves/cook_move.dart';
import 'cook_theme.dart';

typedef MoveBuilder = CookMove Function(MoveSpec spec, {bool guided});

/// One cooking step, full screen: Nenek's instruction, a gesture hint, the
/// move itself and an exit button. A failure shows Nenek's line and starts
/// the step again; after enough trouble the next try is guided.
///
/// Leaving with the exit button records nothing for this step.
class CookStepScreen extends StatefulWidget {
  const CookStepScreen({super.key, required this.runner, this.buildGame = buildMove});

  final CookRunner runner;
  final MoveBuilder buildGame;

  @override
  State<CookStepScreen> createState() => _CookStepScreenState();
}

class _CookStepScreenState extends State<CookStepScreen> {
  static const Duration successPause = Duration(milliseconds: 800);
  static const Duration failPause = Duration(milliseconds: 1600);
  static const Duration hintTime = Duration(seconds: 2);

  late CookBeat _beat;
  late CookMove _game;
  int _round = 0;
  String? _bubble;
  bool _showHint = true;
  bool _leaving = false;
  Timer? _ticker;
  Timer? _pending;
  Timer? _hintTimer;

  MoveSpec get _spec => _beat.spec;

  @override
  void initState() {
    super.initState();
    _beat = widget.runner.beat as CookBeat;
    _build(guided: widget.runner.attempt.guided);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _pending?.cancel();
    _hintTimer?.cancel();
    _unlisten();
    super.dispose();
  }

  void _build({required bool guided}) {
    _round++;
    _game = widget.buildGame(_spec, guided: guided);
    _game.outcome.addListener(_onOutcome);
    _game.tries.addListener(_onTry);
    _showHint = true;
    _hintTimer?.cancel();
    _hintTimer = Timer(hintTime, () {
      if (mounted) setState(() => _showHint = false);
    });
  }

  void _unlisten() {
    _game.outcome.removeListener(_onOutcome);
    _game.tries.removeListener(_onTry);
  }

  void _rebuild({required bool guided}) {
    _unlisten();
    setState(() {
      _bubble = null;
      _build(guided: guided);
    });
  }

  void _tick() {
    if (_leaving || _game.isDone) return;
    widget.runner.attempt.tick(1);
    _guideIfStuck();
  }

  void _onTry() {
    widget.runner.attempt.tryAgain();
    _guideIfStuck();
  }

  /// A move that can't fail turns guided in place when the player is
  /// struggling, keeping everything done so far.
  void _guideIfStuck() {
    if (_spec.canFail || _game.guided || _game.isDone || !widget.runner.attempt.guided) return;
    setState(_game.becomeGuided);
  }

  void _onOutcome() {
    final o = _game.outcome.value;
    if (o == null || _leaving) return;
    switch (o) {
      case Graded():
        Sound.play(Sfx.ding, volume: 0.6);
        setState(() => _bubble = o.grade == 3 ? 'Pandai, cu!' : 'Good, cu.');
        _pending = Timer(successPause, () {
          _leaving = true;
          widget.runner.report(o);
          if (mounted) Navigator.of(context).maybePop();
        });
      case Failed():
        Sound.play(Sfx.aww, volume: 0.6);
        widget.runner.report(o);
        setState(() => _bubble = _spec.failLine);
        _pending = Timer(failPause, () {
          if (mounted) _rebuild(guided: widget.runner.attempt.guided);
        });
    }
  }

  void _exit() {
    _leaving = true;
    _pending?.cancel();
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CookColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(key: const Key('cook_exit'), onPressed: _exit, icon: const Icon(Icons.close_rounded, color: CookColors.ink)),
                Expanded(
                  child: Text(
                    _spec.instruction,
                    key: const Key('cook_instruction'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: CookColors.ink, fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 12),
              ],
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: GameWidget(key: ValueKey(_round), game: _game)),
                  if (_showHint) const Positioned(bottom: 24, left: 0, right: 0, child: _GestureHint()),
                  if (_bubble != null)
                    Positioned(
                      top: 12,
                      left: 16,
                      right: 16,
                      child: _Bubble(text: _bubble!),
                    ),
                  if (_game.guided)
                    const Positioned(
                      top: 12,
                      right: 16,
                      child: Chip(label: Text('Nenek is helping'), backgroundColor: Color(0xFFFFE6B8)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A finger bobbing to show "do something here".
class _GestureHint extends StatefulWidget {
  const _GestureHint();

  @override
  State<_GestureHint> createState() => _GestureHintState();
}

class _GestureHintState extends State<_GestureHint> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Transform.translate(
          offset: Offset(0, -12 * _c.value),
          child: const Icon(Icons.touch_app_rounded, size: 48, color: Color(0xCC4A3426)),
        ),
      ),
    );
  }
}

/// Nenek's speech bubble.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
        ),
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: CookColors.ink, fontSize: 17, fontWeight: FontWeight.w700)),
      ),
    );
  }
}
