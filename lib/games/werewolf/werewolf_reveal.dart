import 'package:flutter/material.dart';

import '../../services/sound.dart';
import 'werewolf_logic.dart';
import 'werewolf_style.dart';
import 'werewolf_theme.dart';

/// The phone goes round once: each player sees their role in secret, only
/// while pressing and holding.
class WerewolfReveal extends StatefulWidget {
  const WerewolfReveal({super.key, required this.game, required this.onDone, this.startIndex = 0, this.onProgress});

  final WerewolfGame game;
  final VoidCallback onDone;

  /// The player whose turn it is first.
  final int startIndex;

  /// Called with the next player's index each time one is done.
  final ValueChanged<int>? onProgress;

  @override
  State<WerewolfReveal> createState() => _WerewolfRevealState();
}

class _WerewolfRevealState extends State<WerewolfReveal> {
  late int _index = widget.startIndex;

  /// True once the right player has said it's them.
  bool _confirmed = false;
  bool _holding = false;

  /// True once this player has looked at least once.
  bool _seen = false;

  bool get _finished => _index >= widget.game.players.length;

  void _next() {
    setState(() {
      _index++;
      _confirmed = false;
      _holding = false;
      _seen = false;
    });
    widget.onProgress?.call(_index);
    Sound.play(Sfx.whoosh, volume: 0.5);
  }

  void _hold(bool down) {
    if (down == _holding) return;
    setState(() {
      _holding = down;
      if (down) _seen = true;
    });
    if (down) Sound.play(Sfx.flip, volume: 0.5);
  }

  String? _packLine(int seat, WTheme theme) {
    final g = widget.game;
    if (g.players[seat].role.team != Team.wolves) return null;
    return theme.packLine([
      for (final i in g.wolfSeats)
        if (i != seat) g.players[i].name,
    ]);
  }

  Widget _title(String text, {double size = 28}) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      color: Colors.white,
      fontSize: size,
      fontWeight: FontWeight.w900,
    ),
  );

  Widget _hint(String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.35),
  );

  @override
  Widget build(BuildContext context) {
    final g = widget.game;
    final theme = WThemeScope.of(context);
    final Widget child;
    if (_finished) {
      child = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🌙', style: TextStyle(fontSize: 72)),
          const SizedBox(height: 12),
          _title('Everyone knows their role'),
          const SizedBox(height: 8),
          _hint('Give the phone back to the ${theme.host}.'),
          const SizedBox(height: 28),
          WButton(
            key: const Key('ww_back_to_narrator'),
            label: "I'm the ${theme.host}",
            onPressed: widget.onDone,
            icon: Icons.record_voice_over,
          ),
        ],
      );
    } else {
      final p = g.players[_index];
      if (!_confirmed) {
        child = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📱', style: TextStyle(fontSize: 72)),
            const SizedBox(height: 12),
            _title('Pass the phone to ${p.name}'),
            const SizedBox(height: 8),
            _hint('Only ${p.name} should look at the screen.'),
            const SizedBox(height: 6),
            _hint('Player ${_index + 1} of ${g.players.length}'),
            const SizedBox(height: 28),
            WButton(
              key: const Key('ww_im'),
              label: "I'm ${p.name}",
              onPressed: () => setState(() => _confirmed = true),
              icon: Icons.person,
            ),
          ],
        );
      } else {
        child = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _title(p.name, size: 24),
            const SizedBox(height: 14),
            Listener(
              key: const Key('ww_hold'),
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => _hold(true),
              onPointerUp: (_) => _hold(false),
              onPointerCancel: (_) => _hold(false),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: 380,
                  minWidth: double.infinity,
                ),
                child: Center(
                  child: _holding
                      ? RoleCard(role: p.role, extra: _packLine(_index, theme))
                      : Container(
                          width: 260,
                          height: 300,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            color: WColors.card,
                            border: Border.all(
                              color: theme.highlight.withValues(alpha: 0.5),
                              width: 2,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.fingerprint,
                                color: theme.highlight,
                                size: 80,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Press and hold\nto see your role',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Let go to hide it',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (_seen && !_holding)
              WButton(
                key: const Key('ww_got_it'),
                label: _index + 1 < g.players.length
                    ? 'Got it, pass it on'
                    : 'Got it',
                onPressed: _next,
                icon: Icons.check,
              ),
          ],
        );
      }
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(child: SingleChildScrollView(child: child)),
    );
  }
}
