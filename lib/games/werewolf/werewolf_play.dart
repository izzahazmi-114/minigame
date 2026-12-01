import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/sound.dart';
import 'werewolf_logic.dart';
import 'werewolf_setup.dart';
import 'werewolf_style.dart';
import 'werewolf_theme.dart';

/// What the narrator's screen is showing.
enum _View {
  nightIntro,
  nightStep,
  seerAnswer,
  closeEyes,
  wake,
  news,
  hunter,
  shot,
  talk,
  vote,
  voted,
  over,
}

/// The narrator's screen: what to say aloud, and who to tap, through every
/// night and day until a side wins.
class WerewolfPlay extends StatefulWidget {
  const WerewolfPlay({
    super.key,
    required this.game,
    required this.options,
    required this.onPlayAgain,
    required this.onNewPlayers,
  });

  final WerewolfGame game;
  final WOptions options;
  final VoidCallback onPlayAgain;
  final VoidCallback onNewPlayers;

  @override
  State<WerewolfPlay> createState() => _WerewolfPlayState();
}

class _WerewolfPlayState extends State<WerewolfPlay> {
  /// How long the narrator pretends to wait for a dead role.
  static const int pretendSeconds = 8;

  _View _view = _View.nightIntro;

  /// The day being played. The engine counts the next night as soon as a
  /// vote ends, so the "voted out" card keeps this number.
  int _day = 1;

  /// The night step that just finished, for "… close your eyes."
  NightStep? _closing;
  int _pretendLeft = 0;
  int _talkLeft = 0;
  Timer? _timer;

  WerewolfGame get g => widget.game;

  @override
  void initState() {
    super.initState();
    Sound.play(Sfx.wind, volume: 0.5);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _go(_View v) {
    _timer?.cancel();
    if (v == _View.wake) _day = g.night;
    setState(() => _view = v);
    if (v == _View.nightStep && (g.stepRoleDead || g.stepNoShots)) _startPretend();
    if (v == _View.talk) _startTalk();
  }

  void _tick(void Function() each) {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(each);
    });
  }

  void _startPretend() {
    _pretendLeft = pretendSeconds;
    _tick(() {
      if (_pretendLeft > 0) _pretendLeft--;
      if (_pretendLeft == 0) _timer?.cancel();
    });
  }

  void _startTalk() {
    _talkLeft = widget.options.talkMinutes * 60;
    _tick(() {
      if (_talkLeft > 0) _talkLeft--;
      if (_talkLeft == 0) {
        _timer?.cancel();
        Sound.play(Sfx.ding);
        _view = _View.vote;
      }
    });
  }

  /// Where to go once the engine has moved on.
  void _follow() {
    switch (g.phase) {
      case WPhase.night:
        _go(_View.nightIntro);
        Sound.play(Sfx.wind, volume: 0.5);
      case WPhase.morning:
        _go(_View.wake);
      case WPhase.hunter:
        _go(_View.hunter);
      case WPhase.day:
        _go(_View.talk);
      case WPhase.over:
        _go(_View.over);
        Sound.play(Sfx.win);
    }
  }

  void _nightPick(int? seat) {
    final step = g.step!;
    g.chooseNight(seat);
    _closing = step;
    Sound.play(Sfx.tap, volume: 0.5);
    _go(
      step == NightStep.seer && seat != null
          ? _View.seerAnswer
          : _View.closeEyes,
    );
  }

  void _afterClose() =>
      g.phase == WPhase.night ? _go(_View.nightStep) : _go(_View.wake);

  void _finishNews() {
    g.finishMorning();
    _follow();
  }

  void _shoot(int seat) {
    g.hunterShoot(seat);
    Sound.play(Sfx.shoot);
    _go(_View.shot);
  }

  void _vote(int? seat) {
    g.vote(seat);
    Sound.play(seat == null ? Sfx.select : Sfx.gameover, volume: 0.7);
    _go(_View.voted);
  }

  /// Everyone's role and who is alive, for the narrator's eyes only.
  void _openNotebook() {
    Sound.play(Sfx.paper, volume: 0.6);
    // The sheet opens above the game, outside its theme, so pass it on.
    final theme = t;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.sheet,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => WThemeScope(
        theme: theme,
        child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.85),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            children: [
              Text("${t.hostTitle}'s notebook", textAlign: TextAlign.center, style: TextStyle(color: t.highlight, fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('Only the ${t.host} should look!', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 14)),
              const SizedBox(height: 14),
              for (final (i, p) in g.players.indexed)
                Container(
                  key: Key('ww_note_$i'),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: p.alive ? WColors.card : const Color(0x22000000), borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      Opacity(opacity: p.alive ? 1 : 0.45, child: RolePicture(role: p.role, height: 56)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, decoration: p.alive ? null : TextDecoration.lineThrough)),
                            Text(t.roleTitle(p.role), style: TextStyle(color: t.teamTextColor(p.role.team), fontSize: 15, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: p.alive ? WColors.village.withValues(alpha: 0.25) : WColors.blood.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(10)),
                        child: Text(p.alive ? 'Alive' : 'Dead', style: TextStyle(color: p.alive ? const Color(0xFFA5D6A7) : const Color(0xFFFF8A80), fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  // ---- Words ----

  WTheme get t => WThemeScope.of(context);

  String _roleName(NightStep s) => t.stepName(s);

  String _stepLine(NightStep s) => t.stepLine(s);

  String _name(int seat) => g.players[seat].name;

  String _withRole(int seat) => widget.options.revealOnDeath
      ? ' They were the ${t.roleEmoji(g.players[seat].role)} ${t.roleTitle(g.players[seat].role)}.'
      : '';

  // ---- Layout ----

  Widget _say(String line, {String? hint}) => Column(
    children: [
      Text(
        'SAY',
        style: TextStyle(
          color: t.highlight,
          fontSize: 13,
          fontWeight: FontWeight.w900,
          letterSpacing: 3,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        '"$line"',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          height: 1.3,
        ),
      ),
      if (hint != null) ...[
        const SizedBox(height: 10),
        Text(
          hint,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 15,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    ],
  );

  Widget _next(VoidCallback onTap, {String label = 'Next'}) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: WButton(key: const Key('ww_next'), label: label, onPressed: onTap),
  );

  Widget _picks(List<int> seats, void Function(int) onPick) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      children: [
        for (final s in seats)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                key: Key('ww_pick_$s'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0x66FFFFFF)),
                  backgroundColor: const Color(0x18FFFFFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onPressed: () => onPick(s),
                child: Text(_name(s)),
              ),
            ),
          ),
      ],
    ),
  );

  /// The Mayor reveal button, while the Mayor may still reveal.
  Widget _mayorButton() => !g.canRevealMayor
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 14),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              key: const Key('ww_mayor'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: t.highlight.withValues(alpha: 0.7)),
                textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              onPressed: () {
                g.revealMayor();
                Sound.play(Sfx.levelup, volume: 0.6);
                setState(() {});
              },
              child: Text('${t.roleEmoji(Role.mayor)} Mayor reveals'),
            ),
          ),
        );

  String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  Widget _body() {
    switch (_view) {
      case _View.nightIntro:
        return Column(
          children: [
            const Text('🌙', style: TextStyle(fontSize: 64)),
            _say(
              'Everyone, close your eyes.',
              hint: 'Night ${g.night}. Wait until every eye is shut.',
            ),
            _next(() => _go(_View.nightStep)),
          ],
        );
      case _View.nightStep:
        final step = g.step!;
        if (g.stepRoleDead || g.stepNoShots) {
          return Column(
            children: [
              _say(
                _stepLine(step),
                hint: g.stepRoleDead
                    ? 'The ${_roleName(step)} is dead. Pretend to wait so nobody can tell.'
                    : 'The ${_roleName(step)} has no shots left. Pretend to wait so nobody can tell.',
              ),
              const SizedBox(height: 20),
              Text(
                _pretendLeft > 0 ? '$_pretendLeft' : '✓',
                key: const Key('ww_pretend'),
                style: TextStyle(
                  color: t.highlight,
                  fontSize: 56,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (_pretendLeft == 0) _next(() => _nightPick(null)),
            ],
          );
        }
        return Column(
          children: [
            _say(
              _stepLine(step),
              hint: 'Wait for them to point, then tap that player.',
            ),
            _picks(g.choices, _nightPick),
            if (g.stepCanPass)
              SizedBox(
                width: double.infinity,
                height: 52,
                child: TextButton(
                  key: const Key('ww_pass'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white70,
                    textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  onPressed: () => _nightPick(null),
                  child: const Text('No shot tonight'),
                ),
              ),
          ],
        );
      case _View.seerAnswer:
        final wolf = g.seerSawWolf ?? false;
        return Column(
          children: [
            Text(wolf ? '👍' : '👎', style: const TextStyle(fontSize: 96)),
            Text(
              wolf ? t.checkYes : t.checkNo,
              style: TextStyle(
                color: wolf ? (t.teamText[Team.wolves] ?? t.accent) : t.teamTextColor(Team.village),
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              t.checkHint,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            _next(() => _go(_View.closeEyes)),
          ],
        );
      case _View.closeEyes:
        return Column(
          children: [
            _say('${_roleName(_closing!)}, close your eyes.'),
            _next(_afterClose),
          ],
        );
      case _View.wake:
        return Column(
          children: [
            const Text('☀️', style: TextStyle(fontSize: 64)),
            _say('Everyone, wake up!'),
            _next(() {
              Sound.play(
                g.lastDeaths.isEmpty ? Sfx.success : Sfx.scare,
                volume: 0.7,
              );
              _go(_View.news);
            }),
          ],
        );
      case _View.news:
        final dead = g.lastDeaths;
        return Column(
          children: [
            Text(
              dead.isEmpty ? '🛡️' : '💀',
              style: const TextStyle(fontSize: 64),
            ),
            _say(
              dead.isEmpty
                  ? 'Nobody died last night!'
                  : 'Last night, ${dead.map(_name).join(' and ')} was killed.${dead.map(_withRole).join()}',
            ),
            if (g.silenced != null) ...[
              const SizedBox(height: 18),
              const Text('🤐', style: TextStyle(fontSize: 48)),
              _say('${_name(g.silenced!)} may not speak today.', hint: 'They can still vote.'),
            ],
            _next(_finishNews),
          ],
        );
      case _View.hunter:
        final h = g.hunter!;
        return Column(
          children: [
            const Text('🏹', style: TextStyle(fontSize: 64)),
            _say(
              '${_name(h)} was the Hunter! Hunter, choose who to shoot.',
              hint: 'Tap who the Hunter points at.',
            ),
            _picks(g.choices, _shoot),
          ],
        );
      case _View.shot:
        final s = g.lastDeaths.first;
        return Column(
          children: [
            const Text('💥', style: TextStyle(fontSize: 64)),
            _say('${_name(s)} was shot.${_withRole(s)}'),
            _next(_follow),
          ],
        );
      case _View.talk:
        return Column(
          children: [
            _say(
              t.talkLine,
              hint: 'Day $_day. Everyone can talk now.',
            ),
            if (g.revealedMayor != null) ...[
              const SizedBox(height: 14),
              _say('${_name(g.revealedMayor!)} is the Mayor!'),
            ],
            const SizedBox(height: 18),
            Text(
              _clock(_talkLeft),
              key: const Key('ww_timer'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 72,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('ww_more_time'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: () => setState(() => _talkLeft += 60),
                    icon: const Icon(Icons.add),
                    label: const Text('1 minute'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('ww_skip_talk'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      backgroundColor: WColors.dayDeep,
                    ),
                    onPressed: () => _go(_View.vote),
                    icon: const Icon(Icons.how_to_vote),
                    label: const Text('Vote now'),
                  ),
                ),
              ],
            ),
            _mayorButton(),
          ],
        );
      case _View.vote:
        return Column(
          children: [
            _say(
              'Raise your hands: who should be voted out?',
              hint: 'Tap the player with the most hands. A tie means nobody.',
            ),
            if (g.revealedMayor != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  '${t.roleEmoji(Role.mayor)} ${_name(g.revealedMayor!)} is the Mayor: their hand counts as two.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: t.highlight, fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            _mayorButton(),
            _picks(g.choices, _vote),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: TextButton(
                key: const Key('ww_no_one'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white70,
                  textStyle: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => _vote(null),
                child: const Text('No one (tie or skip)'),
              ),
            ),
          ],
        );
      case _View.voted:
        final out = g.lastDeaths;
        return Column(
          children: [
            Text(
              out.isEmpty ? '🤷' : '⚖️',
              style: const TextStyle(fontSize: 64),
            ),
            _say(
              out.isEmpty
                  ? 'Nobody was voted out today.'
                  : '${_name(out.first)} was voted out.${_withRole(out.first)}',
            ),
            _next(_follow),
          ],
        );
      case _View.over:
        return _over();
    }
  }

  Widget _over() {
    final w = g.winner!;
    final tanner = g.players.where((p) => p.role == Role.tanner).firstOrNull;
    final (emoji, line, color) = switch (w) {
      Winner.village => ('🎉', t.winVillage, t.teamTextColor(Team.village)),
      Winner.wolves => (t.roleEmoji(Role.werewolf), t.winWolves, t.teamText[Team.wolves] ?? t.accent),
      Winner.tanner => (
        '😵',
        '${tanner?.name ?? 'The Tanner'} the Tanner wins!',
        t.teamTextColor(Team.tanner),
      ),
    };
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 72)),
        Text(
          line,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: color,
            fontSize: 32,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 18),
        for (final p in g.players)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: WColors.card,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                RolePicture(role: p.role, height: 54),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    p.name,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      decoration: p.alive ? null : TextDecoration.lineThrough,
                    ),
                  ),
                ),
                Text(
                  t.roleTitle(p.role),
                  style: TextStyle(
                    color: t.teamTextColor(p.role.team),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        WButton(
          key: const Key('ww_play_again'),
          label: 'Play again',
          onPressed: widget.onPlayAgain,
          color: t.accent,
          icon: Icons.replay,
        ),
        const SizedBox(height: 10),
        WButton(
          key: const Key('ww_new_players'),
          label: 'New players',
          onPressed: widget.onNewPlayers,
          color: const Color(0xFF455A64),
          icon: Icons.group,
        ),
      ],
    );
  }

  bool get _isDay =>
      const {
        _View.wake,
        _View.news,
        _View.talk,
        _View.vote,
        _View.voted,
        _View.hunter,
        _View.shot,
      }.contains(_view) ||
      (_view == _View.over);

  @override
  Widget build(BuildContext context) {
    final alive = g.players.where((p) => p.alive).length;
    return WSky(
      day: _isDay,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
        children: [
          if (_view != _View.over)
            Row(
              children: [
                // On the left, clear of the moon or sun in the corner.
                IconButton(
                  key: const Key('ww_notebook'),
                  tooltip: "${t.hostTitle}'s notebook",
                  color: t.highlight,
                  icon: const Icon(Icons.menu_book),
                  onPressed: _openNotebook,
                ),
                Expanded(
                  child: Text(
                    _isDay ? 'Day $_day · $alive alive' : 'Night ${g.night} · $alive alive',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white54, fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          const SizedBox(height: 18),
          _body(),
        ],
      ),
    );
  }
}
