import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/sound.dart';
import 'imposter_logic.dart';
import 'imposter_style.dart';

/// Clue turns, the talk timer, the vote and the game-over screen. The phone
/// sits in the middle and anyone can tap.
class ImposterPlay extends StatefulWidget {
  const ImposterPlay({
    super.key,
    required this.game,
    required this.setup,
    required this.scores,
    required this.onPlayAgain,
    required this.onNewPlayers,
  });

  final ImposterGame game;
  final IpSetup setup;

  /// Points by name, kept by the caller across games; this game's points are
  /// added once when it ends.
  final Map<String, int> scores;
  final VoidCallback onPlayAgain;
  final VoidCallback onNewPlayers;

  @override
  State<ImposterPlay> createState() => _ImposterPlayState();
}

class _ImposterPlayState extends State<ImposterPlay> {
  ImposterGame get g => widget.game;

  Timer? _timer;
  int _left = 0;

  /// True once the Blank's guess has been shown to the group.
  bool _guessShown = false;
  bool _scored = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Runs a game step, then starts the timer or adds the points as needed.
  void _act(void Function() step) {
    final before = g.phase;
    setState(step);
    if (g.phase == IPhase.discuss && before != IPhase.discuss) _startTimer();
    if (g.phase != IPhase.discuss) _timer?.cancel();
    if (g.phase == IPhase.over && !_scored) {
      _scored = true;
      g.points().forEach((seat, pts) {
        final name = g.players[seat].name;
        widget.scores[name] = (widget.scores[name] ?? 0) + pts;
      });
      Sound.play(Sfx.win);
    }
  }

  void _startTimer() {
    _left = widget.setup.talkMinutes * 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_left <= 1) {
        Sound.play(Sfx.ding);
        _act(g.startVote);
      } else {
        setState(() => _left--);
      }
    });
  }

  String _clock(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  Widget _page(List<Widget> children) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
    children: children,
  );

  Widget _pick(int seat) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: IButton(
      key: Key('iw_pick_$seat'),
      label: g.players[seat].name,
      onPressed: () {
        _act(() => g.vote(seat));
        final role = g.players[seat].role;
        Sound.play(role == IRole.civilian ? Sfx.error : Sfx.success, volume: 0.7);
      },
      color: const Color(0x33FFFFFF),
      icon: Icons.how_to_vote,
    ),
  );

  Widget _clues() {
    final order = g.clueOrder;
    return _page([
      iTitle('Round ${g.round}', size: 22),
      const SizedBox(height: 24),
      const Text('🗣️', textAlign: TextAlign.center, style: TextStyle(fontSize: 64)),
      const SizedBox(height: 8),
      iTitle('${g.players[g.clueSeat].name}, give your clue'),
      const SizedBox(height: 8),
      iHint('Say one word or a short phrase about your word.'),
      const SizedBox(height: 20),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < order.length; i++)
            Chip(
              avatar: Icon(
                i < g.clueIndex ? Icons.check_circle : (i == g.clueIndex ? Icons.record_voice_over : Icons.circle_outlined),
                size: 18,
                color: i == g.clueIndex ? IColors.coral : Colors.black54,
              ),
              label: Text(g.players[order[i]].name, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      const SizedBox(height: 28),
      IButton(
        key: const Key('iw_clue_next'),
        label: g.clueIndex + 1 < order.length ? 'Next player' : 'Everyone has given a clue',
        onPressed: () {
          Sound.play(Sfx.tap, volume: 0.5);
          _act(g.nextClue);
        },
        color: IColors.coral,
      ),
    ]);
  }

  Widget _discuss() => _page([
    iTitle('Round ${g.round}', size: 22),
    const SizedBox(height: 24),
    iTitle('Talk it over'),
    const SizedBox(height: 8),
    iHint('Who gave a strange clue? Who is the imposter?'),
    const SizedBox(height: 24),
    Text(
      _clock(_left),
      key: const Key('iw_timer'),
      textAlign: TextAlign.center,
      style: const TextStyle(color: IColors.cream, fontSize: 72, fontWeight: FontWeight.w900),
    ),
    const SizedBox(height: 24),
    Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('iw_more_time'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(54),
              side: const BorderSide(color: Colors.white54),
            ),
            onPressed: () => setState(() => _left += 60),
            icon: const Icon(Icons.more_time),
            label: const Text('+1 minute'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            key: const Key('iw_skip_talk'),
            style: FilledButton.styleFrom(backgroundColor: IColors.coral, minimumSize: const Size.fromHeight(54)),
            onPressed: () => _act(g.startVote),
            icon: const Icon(Icons.how_to_vote),
            label: const Text('Vote now'),
          ),
        ),
      ],
    ),
  ]);

  Widget _vote() => _page([
    iTitle('Vote', size: 30),
    const SizedBox(height: 8),
    iHint('Point at who you think is the imposter. Tap the player with the most votes.'),
    const SizedBox(height: 20),
    for (final seat in g.living) _pick(seat),
    const SizedBox(height: 6),
    TextButton.icon(
      key: const Key('iw_tie'),
      onPressed: () => _act(() => g.vote(null)),
      icon: const Icon(Icons.balance, color: Colors.white70),
      label: const Text('Tie, no one is out', style: TextStyle(color: Colors.white70, fontSize: 16)),
    ),
  ]);

  Widget _votedOut() {
    final p = g.players[g.lastOut!];
    final line = switch (p.role) {
      IRole.imposter => 'Imposter!',
      IRole.blank => 'Blank!',
      IRole.civilian => 'Not the imposter',
    };
    return _page([
      const SizedBox(height: 24),
      iTitle('${p.name} is out'),
      const SizedBox(height: 20),
      Icon(roleIcon(p.role), size: 96, color: roleColor(p.role)),
      const SizedBox(height: 12),
      Text(
        line,
        textAlign: TextAlign.center,
        style: TextStyle(color: roleColor(p.role), fontSize: 34, fontWeight: FontWeight.w900),
      ),
      const SizedBox(height: 32),
      IButton(
        key: const Key('iw_out_next'),
        label: p.role == IRole.blank ? 'Guess the word' : 'Next',
        onPressed: () => _act(g.continueAfterVote),
        color: IColors.coral,
      ),
    ]);
  }

  Widget _blankGuess() {
    final name = g.players[g.lastOut!].name;
    return _page([
      const SizedBox(height: 24),
      iTitle('$name, say your guess out loud'),
      const SizedBox(height: 8),
      iHint('Guess the civilians\' word. Then show everyone.'),
      const SizedBox(height: 28),
      if (!_guessShown)
        IButton(
          key: const Key('iw_guess_show'),
          label: 'Show the word',
          onPressed: () => setState(() => _guessShown = true),
          color: IColors.coral,
          icon: Icons.visibility,
        )
      else ...[
        iHint('The word was'),
        const SizedBox(height: 6),
        iTitle(g.civilianWord, size: 38),
        const SizedBox(height: 28),
        IButton(
          key: const Key('iw_guess_right'),
          label: 'Guessed right',
          onPressed: () => _act(() => g.blankGuess(true)),
          color: IColors.civilian,
          icon: Icons.check,
        ),
        const SizedBox(height: 10),
        IButton(
          key: const Key('iw_guess_wrong'),
          label: 'Wrong',
          onPressed: () => _act(() => g.blankGuess(false)),
          color: IColors.imposter,
          icon: Icons.close,
        ),
      ],
    ]);
  }

  String _headline() {
    switch (g.winner!) {
      case IWinner.civilians:
        return 'Civilians win!';
      case IWinner.blank:
        return '${g.players[g.lastOut!].name} the Blank wins!';
      case IWinner.imposters:
        final imps = g.players.where((p) => p.role == IRole.imposter).length;
        return imps == 1 ? 'The imposter wins!' : 'The imposters win!';
    }
  }

  Widget _over() {
    final table = widget.scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final style = const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700);
    return _page([
      const Text('🏆', textAlign: TextAlign.center, style: TextStyle(fontSize: 64)),
      iTitle(_headline(), size: 30),
      const SizedBox(height: 14),
      iHint('Civilians: ${g.civilianWord}'),
      iHint('Imposter: ${g.imposterWord}'),
      const SizedBox(height: 16),
      Material(
        color: IColors.card,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            for (var i = 0; i < g.players.length; i++)
              ListTile(
                dense: true,
                leading: Icon(roleIcon(g.players[i].role), color: roleColor(g.players[i].role)),
                title: Text(g.players[i].name, style: style),
                subtitle: Text(
                  '${g.players[i].role.title} · ${g.wordOf(i) ?? 'no word'}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
          ],
        ),
      ),
      if (table.isNotEmpty) ...[
        const SizedBox(height: 16),
        iTitle('Scores', size: 20),
        const SizedBox(height: 8),
        Material(
          color: IColors.card,
          borderRadius: BorderRadius.circular(18),
          child: Column(
            children: [
              for (final e in table)
                ListTile(
                  dense: true,
                  title: Text(e.key, style: style),
                  trailing: Text(
                    '${e.value}',
                    style: const TextStyle(color: IColors.cream, fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 22),
      IButton(
        key: const Key('iw_play_again'),
        label: 'Play again',
        onPressed: widget.onPlayAgain,
        color: IColors.coral,
        icon: Icons.replay,
      ),
      const SizedBox(height: 10),
      IButton(
        key: const Key('iw_new_players'),
        label: 'New players',
        onPressed: widget.onNewPlayers,
        color: const Color(0x33FFFFFF),
        icon: Icons.group,
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => switch (g.phase) {
    IPhase.clues => _clues(),
    IPhase.discuss => _discuss(),
    IPhase.vote => _vote(),
    IPhase.votedOut => _votedOut(),
    IPhase.blankGuess => _blankGuess(),
    IPhase.over => _over(),
  };
}
