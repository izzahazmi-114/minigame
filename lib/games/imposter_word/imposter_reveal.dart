import 'package:flutter/material.dart';

import '../../services/sound.dart';
import 'imposter_logic.dart';
import 'imposter_style.dart';

/// The phone goes round once: each player sees their word in secret, only
/// while pressing and holding. Nobody is told their role.
class ImposterReveal extends StatefulWidget {
  const ImposterReveal({super.key, required this.game, required this.onDone, this.showRoles = false});

  final ImposterGame game;

  /// Also shows each player their role card (the "Imposter knows" option).
  final bool showRoles;
  final VoidCallback onDone;

  @override
  State<ImposterReveal> createState() => _ImposterRevealState();
}

class _ImposterRevealState extends State<ImposterReveal> {
  int _index = 0;

  /// True once the right player has said it's them.
  bool _confirmed = false;
  bool _holding = false;

  /// True once this player has looked at least once.
  bool _seen = false;

  final TapGuard _guard = TapGuard();

  @override
  void dispose() {
    _guard.dispose();
    super.dispose();
  }

  bool get _finished => _index >= widget.game.players.length;

  void _next() {
    setState(() {
      _index++;
      _confirmed = false;
      _holding = false;
      _seen = false;
    });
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

  Widget _wordCard(String? word) {
    return Container(
      width: 280,
      height: word == null ? null : 300,
      padding: EdgeInsets.all(word == null ? 16 : 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [IColors.coral, Color(0xFFBF360C)],
        ),
        border: Border.all(color: IColors.cream, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (word == null)
            const RoleArt(role: IRole.blank, height: 220, imageKey: Key('iw_art_blank'))
          else
            const Text(
              'Your word',
              style: TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.w700),
            ),
          SizedBox(height: word == null ? 10 : 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              word ?? 'You have no word',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900),
            ),
          ),
          if (word == null) ...[
            const SizedBox(height: 12),
            const Text(
              'Listen to the clues and blend in',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ],
      ),
    );
  }

  /// The role card with the word under it, for the "Imposter knows" option.
  Widget _roleCard(IRole role, String word) {
    final c = roleColor(role);
    return Container(
      width: 280,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c, Color.lerp(c, Colors.black, 0.55)!],
        ),
        border: Border.all(color: IColors.cream, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RoleArt(role: role, height: 220, imageKey: Key('iw_art_${role.name}')),
          const SizedBox(height: 10),
          Text(
            role == IRole.imposter ? 'You are the imposter' : 'You are a civilian',
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            role == IRole.imposter ? 'Your word is a little different. Blend in!' : 'Your word',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              word,
              style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cover() => Container(
    width: 260,
    height: 300,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      color: IColors.card,
      border: Border.all(color: IColors.cream.withValues(alpha: 0.5), width: 2),
    ),
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.fingerprint, color: IColors.cream, size: 80),
        SizedBox(height: 12),
        Text(
          'Press and hold\nto see your word',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 6),
        Text('Let go to hide it', style: TextStyle(color: Colors.white60, fontSize: 14)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final g = widget.game;
    final Widget child;
    if (_finished) {
      child = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🗣️', style: TextStyle(fontSize: 72)),
          const SizedBox(height: 12),
          iTitle('Everyone has a word'),
          const SizedBox(height: 8),
          iHint('Put the phone in the middle where everyone can see it.'),
          const SizedBox(height: 28),
          IButton(
            key: const Key('iw_to_middle'),
            label: 'Start the clues',
            onPressed: () => _guard.run(widget.onDone),
            color: IColors.coral,
            icon: Icons.play_arrow_rounded,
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
            iTitle('Pass the phone to ${p.name}'),
            const SizedBox(height: 8),
            iHint('Only ${p.name} should look at the screen.'),
            const SizedBox(height: 6),
            iHint('Player ${_index + 1} of ${g.players.length}'),
            const SizedBox(height: 28),
            IButton(
              key: const Key('iw_im'),
              label: "I'm ${p.name}",
              onPressed: () => _guard.run(() => setState(() => _confirmed = true)),
              icon: Icons.person,
            ),
          ],
        );
      } else {
        child = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            iTitle(p.name, size: 24),
            const SizedBox(height: 14),
            Listener(
              key: const Key('iw_hold'),
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => _hold(true),
              onPointerUp: (_) => _hold(false),
              onPointerCancel: (_) => _hold(false),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 340, minWidth: double.infinity),
                child: Center(
                  child: !_holding
                      ? _cover()
                      : widget.showRoles && g.players[_index].role != IRole.blank
                      ? _roleCard(g.players[_index].role, g.wordOf(_index)!)
                      : _wordCard(g.wordOf(_index)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (_seen && !_holding)
              IButton(
                key: const Key('iw_got_it'),
                label: _index + 1 < g.players.length ? 'Got it, pass it on' : 'Got it',
                onPressed: () => _guard.run(_next),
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
