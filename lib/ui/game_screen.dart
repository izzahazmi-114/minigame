import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../shared/mini_game.dart';

/// Hosts any [MiniGame] with a score bar, a pause button and a game-over
/// panel drawn in Flutter on top of the game.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.game,
    required this.title,
    required this.accent,
    this.howToPlay,
    this.extraHud,
  });

  final MiniGame game;
  final String title;
  final Color accent;
  final String? howToPlay;

  /// Extra widget shown under the score bar, for example a "next" preview.
  final Widget? extraHud;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool _paused = false;
  bool _showHint = true;

  MiniGame get game => widget.game;

  void _togglePause() {
    setState(() => _paused = !_paused);
    _paused ? game.pauseEngine() : game.resumeEngine();
  }

  void _restart() {
    setState(() => _paused = false);
    game.restart();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Listener(
              onPointerDown: (_) {
                if (_showHint) setState(() => _showHint = false);
              },
              child: GameWidget(game: game),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _topBar(context),
                  if (widget.extraHud != null)
                    Align(alignment: Alignment.centerRight, child: widget.extraHud),
                ],
              ),
            ),
          ),
          if (_showHint && widget.howToPlay != null)
            IgnorePointer(
              child: Align(
                alignment: const Alignment(0, 0.85),
                child: _pill(widget.howToPlay!),
              ),
            ),
          ValueListenableBuilder<bool>(
            valueListenable: game.isGameOver,
            builder: (context, over, _) {
              if (over) return _panel('Game over', showResume: false);
              if (_paused) return _panel('Paused', showResume: true);
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Row(
      children: [
        _roundButton(Icons.arrow_back, () => Navigator.of(context).pop()),
        const Spacer(),
        ValueListenableBuilder<int>(
          valueListenable: game.score,
          builder: (_, score, _) => _pill('$score', large: true),
        ),
        const Spacer(),
        _roundButton(_paused ? Icons.play_arrow : Icons.pause, _togglePause),
      ],
    );
  }

  Widget _panel(String heading, {required bool showResume}) {
    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(heading, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 16),
                ValueListenableBuilder<int>(
                  valueListenable: game.score,
                  builder: (_, s, _) => Text('Score  $s', style: const TextStyle(fontSize: 20)),
                ),
                ValueListenableBuilder<int>(
                  valueListenable: game.best,
                  builder: (_, b, _) => Text('Best  $b', style: const TextStyle(fontSize: 16)),
                ),
                const SizedBox(height: 24),
                if (showResume) ...[
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: widget.accent),
                    onPressed: _togglePause,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Resume'),
                  ),
                  const SizedBox(height: 8),
                ],
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: widget.accent),
                  onPressed: _restart,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Play again'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Back to menu'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(String text, {bool large = false}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: large ? 20 : 16, vertical: large ? 6 : 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontSize: large ? 28 : 15,
          fontWeight: large ? FontWeight.bold : FontWeight.w500,
        ),
      ),
    );
  }

  Widget _roundButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.black.withValues(alpha: 0.35),
      shape: const CircleBorder(),
      child: IconButton(icon: Icon(icon, color: Colors.white), onPressed: onTap),
    );
  }
}
