import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/sound.dart';
import '../shared/mini_game.dart';

/// A small pill showing a line of game status, such as "Level 2".
class StatusPill extends StatelessWidget {
  const StatusPill(this.text, {super.key});

  final ValueListenable<String> text;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: text,
      builder: (_, value, _) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -0.3), end: Offset.zero).animate(anim),
            child: child,
          ),
        ),
        child: _Glass(
          key: ValueKey(value),
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

/// Translucent dark rounded box used for every HUD element.
class _Glass extends StatelessWidget {
  const _Glass({super.key, required this.child, this.padding, this.margin});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: child,
    );
  }
}

/// Hosts any [MiniGame] with a score bar, a pause button, a how-to-play card
/// and a results panel, all drawn in Flutter on top of the game.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.game,
    required this.title,
    required this.accent,
    this.howToPlay,
    this.tips = const [],
    this.icon,
    this.extraHud,
    this.results,
  });

  final MiniGame game;
  final String title;
  final Color accent;

  /// The one-line control summary, shown big on the intro card.
  final String? howToPlay;

  /// A few short rules shown under [howToPlay] on the intro card.
  final List<String> tips;
  final IconData? icon;

  /// Extra widget shown under the score bar, for example a "next" preview.
  final Widget? extraHud;

  /// Extra lines on the game-over panel, such as a scorecard. Built when the
  /// panel opens so it reflects the finished run.
  final Widget Function()? results;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  bool _paused = false;
  bool _intro = true;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  MiniGame get game => widget.game;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    game.shakeCount.addListener(_onShake);
    // Let the game load and draw its first frame, then hold it still until
    // the intro card is dismissed.
    game.mounted.then((_) {
      if (mounted && _intro) game.pauseEngine();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    game.shakeCount.removeListener(_onShake);
    _shake.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Leaving the app mid-run pauses it instead of letting the player lose.
    if (state != AppLifecycleState.resumed && !_paused && !_intro && !game.isGameOver.value) {
      _togglePause();
    }
  }

  void _onShake() => _shake.forward(from: 0);

  void _startPlaying() {
    setState(() => _intro = false);
    game.resumeEngine();
  }

  void _togglePause() {
    if (_intro) return;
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
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _shake,
              builder: (_, child) {
                final t = _shake.value;
                final fade = (1 - t) * (1 - t);
                final s = game.shakeStrength * fade;
                return Transform.translate(
                  offset: Offset(sin(t * 55) * s, cos(t * 43) * s * 0.6),
                  child: child,
                );
              },
              child: Listener(
                onPointerDown: (_) => game.onPress(),
                onPointerUp: (_) => game.onRelease(),
                onPointerCancel: (_) => game.onRelease(),
                child: GameWidget(game: game),
              ),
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
          ValueListenableBuilder<bool>(
            valueListenable: game.isGameOver,
            builder: (context, over, _) {
              final Widget panel;
              if (_intro) {
                panel = _IntroCard(
                  key: const ValueKey('intro'),
                  title: widget.title,
                  accent: widget.accent,
                  icon: widget.icon,
                  howToPlay: widget.howToPlay,
                  tips: widget.tips,
                  best: game.best,
                  onStart: _startPlaying,
                );
              } else if (over) {
                panel = _gameOverPanel();
              } else if (_paused) {
                panel = _pausePanel();
              } else {
                panel = const SizedBox.shrink(key: ValueKey('none'));
              }
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(anim), child: child),
                ),
                child: panel,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _roundButton(Icons.arrow_back_rounded, 'Back', () => Navigator.of(context).pop()),
        const SizedBox(width: 8),
        const SoundButton(),
        const Spacer(),
        _Glass(
          padding: const EdgeInsets.fromLTRB(22, 2, 22, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<int>(
                valueListenable: game.score,
                builder: (_, score, _) => TweenAnimationBuilder<double>(
                  key: ValueKey(score),
                  tween: Tween(begin: score == 0 ? 1.0 : 1.2, end: 1.0),
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutBack,
                  builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
                  child: Text(
                    '$score',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<int>(
                valueListenable: game.best,
                builder: (_, best, _) => Text(
                  'BEST $best',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        _roundButton(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded, _paused ? 'Resume' : 'Pause', _togglePause),
      ],
    );
  }

  Widget _pausePanel() {
    return _Panel(
      key: const ValueKey('paused'),
      children: [
        Icon(Icons.pause_circle_filled_rounded, size: 56, color: widget.accent),
        const SizedBox(height: 8),
        Text('Paused', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
        if (widget.howToPlay != null) ...[
          const SizedBox(height: 8),
          Text(widget.howToPlay!, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade700)),
        ],
        const SizedBox(height: 16),
        _statRow(),
        const SizedBox(height: 24),
        _primaryButton(Icons.play_arrow_rounded, 'Resume', _togglePause),
        const SizedBox(height: 8),
        _secondaryButton(Icons.refresh_rounded, 'Restart', _restart),
        _menuButton(),
      ],
    );
  }

  Widget _gameOverPanel() {
    return _Panel(
      key: const ValueKey('over'),
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: game.newBest,
          builder: (_, isNew, _) => isNew ? _NewBestBadge(accent: widget.accent) : const SizedBox.shrink(),
        ),
        Text(
          'Game over',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: game.score.value.toDouble()),
          duration: Duration(milliseconds: min(1200, 300 + game.score.value * 8)),
          curve: Curves.easeOutCubic,
          builder: (_, v, _) => Text(
            '${v.round()}',
            style: TextStyle(
              fontSize: 56,
              fontWeight: FontWeight.w900,
              color: widget.accent,
              height: 1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        ValueListenableBuilder<int>(
          valueListenable: game.best,
          builder: (_, b, _) => Text('Best  $b', style: TextStyle(fontSize: 15, color: Colors.grey.shade700)),
        ),
        if (widget.results != null) ...[
          const SizedBox(height: 16),
          widget.results!(),
        ],
        const SizedBox(height: 24),
        _primaryButton(Icons.refresh_rounded, 'Play again', _restart),
        _menuButton(),
      ],
    );
  }

  Widget _statRow() {
    Widget stat(String label, ValueListenable<int> v) => Expanded(
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 12, letterSpacing: 1, color: Colors.grey.shade600, fontWeight: FontWeight.w700)),
          ValueListenableBuilder<int>(
            valueListenable: v,
            builder: (_, n, _) => Text('$n', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    return Row(children: [stat('SCORE', game.score), stat('BEST', game.best)]);
  }

  Widget _primaryButton(IconData icon, String label, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: widget.accent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        onPressed: () {
          Sound.play(Sfx.select);
          onTap();
        },
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }

  Widget _secondaryButton(IconData icon, String label, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: widget.accent,
          side: BorderSide(color: widget.accent.withValues(alpha: 0.5), width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        onPressed: () {
          Sound.play(Sfx.select);
          onTap();
        },
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }

  Widget _menuButton() {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text('Back to menu', style: TextStyle(color: Colors.grey.shade700)),
      ),
    );
  }

  Widget _roundButton(IconData icon, String tooltip, VoidCallback onTap) {
    return Material(
      color: Colors.black.withValues(alpha: 0.38),
      shape: CircleBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.14))),
      child: IconButton(icon: Icon(icon, color: Colors.white), tooltip: tooltip, onPressed: onTap),
    );
  }
}

/// Turns sound effects on and off. The choice is remembered.
class SoundButton extends StatelessWidget {
  const SoundButton({super.key, this.background = const Color(0x61000000)});

  final Color background;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Sound.on,
      builder: (_, on, _) => Material(
        color: background,
        shape: CircleBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.14))),
        child: IconButton(
          icon: Icon(on ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: Colors.white),
          tooltip: on ? 'Sound off' : 'Sound on',
          onPressed: Sound.toggle,
        ),
      ),
    );
  }
}

/// A dimmed backdrop with a white card in the middle.
class _Panel extends StatelessWidget {
  const _Panel({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.55),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 30, offset: Offset(0, 12))],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      ),
    );
  }
}

class _NewBestBadge extends StatelessWidget {
  const _NewBestBadge({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.elasticOut,
      builder: (_, t, child) => Transform.scale(scale: t, child: child),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFFFC94A), Color(0xFFFF8A3D)]),
          borderRadius: BorderRadius.circular(40),
          boxShadow: [BoxShadow(color: const Color(0xFFFF8A3D).withValues(alpha: 0.5), blurRadius: 12)],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.emoji_events_rounded, color: Colors.white, size: 20),
            SizedBox(width: 6),
            Text('NEW BEST!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1)),
          ],
        ),
      ),
    );
  }
}

/// Shown when a game opens: what the game is, how to play, and a big
/// "tap to play". The game waits behind it until tapped.
class _IntroCard extends StatefulWidget {
  const _IntroCard({
    super.key,
    required this.title,
    required this.accent,
    required this.icon,
    required this.howToPlay,
    required this.tips,
    required this.best,
    required this.onStart,
  });

  final String title;
  final Color accent;
  final IconData? icon;
  final String? howToPlay;
  final List<String> tips;
  final ValueListenable<int> best;
  final VoidCallback onStart;

  @override
  State<_IntroCard> createState() => _IntroCardState();
}

class _IntroCardState extends State<_IntroCard> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onStart,
      child: _Panel(
        children: [
          if (widget.icon != null)
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [widget.accent, Color.lerp(widget.accent, Colors.white, 0.35)!],
                ),
                boxShadow: [BoxShadow(color: widget.accent.withValues(alpha: 0.4), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: Icon(widget.icon, color: Colors.white, size: 40),
            ),
          const SizedBox(height: 14),
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          if (widget.howToPlay != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: widget.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.touch_app_rounded, color: widget.accent, size: 20),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.howToPlay!,
                      style: TextStyle(color: widget.accent, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (widget.tips.isNotEmpty) ...[
            const SizedBox(height: 14),
            for (final tip in widget.tips)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6, right: 10),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(color: widget.accent, shape: BoxShape.circle),
                      ),
                    ),
                    Expanded(child: Text(tip, style: TextStyle(color: Colors.grey.shade800, height: 1.3))),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 14),
          ValueListenableBuilder<int>(
            valueListenable: widget.best,
            builder: (_, b, _) => b > 0
                ? Text('Your best: $b', style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w600))
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 16),
          ScaleTransition(
            scale: Tween(begin: 0.96, end: 1.04).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: widget.accent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                onPressed: widget.onStart,
                icon: const Icon(Icons.play_arrow_rounded, size: 28),
                label: const Text('Tap to play'),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
