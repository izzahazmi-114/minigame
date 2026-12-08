import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/sound.dart';
import 'werewolf_logic.dart';
import 'werewolf_rules.dart';
import 'werewolf_save.dart';
import 'werewolf_setup.dart';
import 'werewolf_style.dart';
import 'werewolf_theme.dart';

/// The narrator's screen: what to say aloud, and who to tap, through every
/// night and day until a side wins.
class WerewolfPlay extends StatefulWidget {
  const WerewolfPlay({
    super.key,
    required this.game,
    required this.options,
    required this.onPlayAgain,
    required this.onNewPlayers,
    this.spots = const [],
    this.spot,
    this.onProgress,
  });

  /// The game to start from; the screen plays on with its own copy once
  /// the host undoes a tap.
  final WerewolfGame game;
  final WOptions options;
  final VoidCallback onPlayAgain;
  final VoidCallback onNewPlayers;

  /// The spot each of [game]'s taps was made on, oldest first.
  final List<HostSpot> spots;

  /// The screen to open on; by default the start of the game.
  final HostSpot? spot;

  /// Called after every screen change, tap and undo.
  final void Function(WerewolfGame game, List<HostSpot> spots, HostSpot spot)? onProgress;

  @override
  State<WerewolfPlay> createState() => _WerewolfPlayState();
}

class _WerewolfPlayState extends State<WerewolfPlay> {
  /// How long the narrator pretends to wait for a dead role.
  static const int pretendSeconds = 8;

  late WerewolfGame _g = widget.game;

  /// The spot each of [_g]'s taps was made on, for undo.
  late final List<HostSpot> _spots = [...widget.spots];

  HostView _view = HostView.nightIntro;

  /// Players the narrator marked as tied, before a re-vote.
  final Set<int> _tied = {};

  /// How the day ended with nobody out: null (skipped), 'tie' or 'still'.
  String? _tieEnd;
  int _wordsLeft = 0;

  /// The day being played. The engine counts the next night as soon as a
  /// vote ends, so the "voted out" card keeps this number.
  int _day = 1;

  /// The night step that just finished, for "… close your eyes."
  NightStep? _closing;
  int _pretendLeft = 0;
  int _talkLeft = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    assert(widget.spots.length == widget.game.taps.length);
    _restore(widget.spot ?? HostSpot(view: widget.options.announceRoles ? HostView.announce : HostView.nightIntro, day: 1));
    _startTimers();
    // A resumed game may open by day.
    if (widget.spot == null) Sound.play(Sfx.wind, volume: 0.5);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _go(HostView v) {
    if (v == HostView.wake) _day = _g.night;
    setState(() => _view = v);
    _startTimers();
    _progress();
  }

  /// Starts the countdown the current view runs, if any.
  void _startTimers() {
    _timer?.cancel();
    if (_view == HostView.nightStep && (_g.stepRoleDead || _g.stepNoShots || _g.stepNoTargets)) _startPretend();
    if (_view == HostView.talk) _startTalk();
    if (_view == HostView.lastWords) _startWords();
  }

  HostSpot get _spot => HostSpot(view: _view, day: _day, tied: _tied.toList()..sort(), tieEnd: _tieEnd, closing: _closing);

  void _restore(HostSpot s) {
    _view = s.view;
    _day = s.day;
    _tied
      ..clear()
      ..addAll(s.tied);
    _tieEnd = s.tieEnd;
    _closing = s.closing;
  }

  void _progress() => widget.onProgress?.call(_g, List.unmodifiable(_spots), _spot);

  /// Every engine call goes through here, so it can be undone.
  bool _tap(Tap tap) {
    final spot = _spot;
    final changed = _g.apply(tap);
    if (changed) _spots.add(spot);
    return changed;
  }

  /// Takes back the last tap and shows the screen it was made on.
  void _undo() {
    _g = _g.undone();
    final s = _spots.removeLast();
    _restore(s);
    _go(s.view);
  }

  /// What the undo button takes back. By day, with every eye open, a night
  /// pick isn't named.
  String _undoLabel(Tap tap) => switch (tap.kind) {
    TapKind.night when _isDay => "last night's pick",
    TapKind.night => tap.seat == null ? '${t.stepName(tap.step!)}: no pick' : '${t.stepName(tap.step!)} → ${_name(tap.seat!)}',
    TapKind.morning => 'morning news',
    TapKind.hunter => '${t.roleTitle(Role.hunter)} shot → ${_name(tap.seat!)}',
    TapKind.vote => tap.seat == null ? 'vote: nobody out' : 'vote → ${_name(tap.seat!)}',
    TapKind.revote => 're-vote',
    TapKind.tie => 'tie: nobody out',
    TapKind.mayor => '${t.roleTitle(Role.mayor)} reveal',
  };

  void _startWords() {
    _wordsLeft = widget.options.lastWords;
    _tick(() {
      if (_wordsLeft > 0) _wordsLeft--;
      if (_wordsLeft == 0) {
        _timer?.cancel();
        _view = HostView.voted;
      }
    });
  }

  /// Runs [each] every second; reports progress when it changes the view.
  void _tick(void Function() each) {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final view = _view;
      setState(each);
      if (_view != view) _progress();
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
        _view = HostView.vote;
      }
    });
  }

  /// Where to go once the engine has moved on.
  void _follow() {
    switch (_g.phase) {
      case WPhase.night:
        _go(HostView.nightIntro);
        Sound.play(Sfx.wind, volume: 0.5);
      case WPhase.morning:
        _go(HostView.wake);
      case WPhase.hunter:
        _go(HostView.hunter);
      case WPhase.day:
        _go(HostView.talk);
      case WPhase.over:
        _go(HostView.over);
        Sound.play(Sfx.win);
    }
  }

  void _nightPick(int? seat) {
    final step = _g.step!;
    _tap(Tap.night(step, seat));
    _closing = step;
    Sound.play(Sfx.tap, volume: 0.5);
    _go(
      step == NightStep.seer && seat != null
          ? HostView.seerAnswer
          : HostView.closeEyes,
    );
  }

  void _afterClose() =>
      _g.phase == WPhase.night ? _go(HostView.nightStep) : _go(HostView.wake);

  void _finishNews() {
    _tap(const Tap.morning());
    _follow();
  }

  void _shoot(int seat) {
    _tap(Tap.hunter(seat));
    Sound.play(Sfx.shoot);
    _go(HostView.shot);
  }

  /// [stillTie] when a re-vote tied again.
  void _vote(int? seat, {bool stillTie = false}) {
    _tap(Tap.vote(seat));
    _tieEnd = stillTie ? 'still' : null;
    Sound.play(seat == null ? Sfx.select : Sfx.gameover, volume: 0.7);
    final out = seat != null && _g.lastDeaths.isNotEmpty;
    _go(out && widget.options.lastWords > 0 ? HostView.lastWords : HostView.voted);
  }

  /// "🎩 Godfather, 🔍 Detective and 2 🧑 Civilians": the roles in play,
  /// the werewolf team first.
  String _roleList() {
    const order = [
      Role.godfather,
      Role.silencer,
      Role.werewolf,
      Role.whiteWerewolf,
      Role.seer,
      Role.doctor,
      Role.bodyguard,
      Role.vigilante,
      Role.hunter,
      Role.mayor,
      Role.serialKiller,
      Role.tanner,
      Role.cursed,
      Role.villager,
    ];
    final items = <String>[];
    for (final r in order) {
      final n = _g.players.where((p) => p.role == r).length;
      if (n == 0) continue;
      final e = t.roleEmoji(r);
      items.add(switch (r) {
        Role.werewolf => '$e ${t.teamCount(n)}',
        Role.villager => '$n $e ${t.roleTitle(r)}${n > 1 ? 's' : ''}',
        _ => '$e ${t.roleTitle(r)}',
      });
    }
    if (items.length == 1) return items.first;
    return '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}';
  }

  /// One line of the notebook's night log.
  String _logLine(LogLine l) {
    final who = l.seat == null ? '' : _name(l.seat!);
    return switch (l.kind) {
      LogKind.target => '${t.stepName(NightStep.wolves)} → $who',
      LogKind.silence => '${t.stepName(NightStep.silencer)} → $who',
      LogKind.guard => '${t.stepName(NightStep.bodyguard)} → $who',
      LogKind.save => '${t.stepName(NightStep.doctor)} → $who',
      LogKind.check => '${t.stepName(NightStep.seer)} → $who: ${l.sawWolf == true ? t.checkYes : t.checkNo}',
      LogKind.shot => '${t.stepName(NightStep.vigilante)} shot $who (${l.shotsLeft} left)',
      LogKind.pass => '${t.stepName(NightStep.vigilante)} passed (${l.shotsLeft} left)',
      LogKind.died => '💀 $who died',
      LogKind.nobodyDied => '🛡️ Nobody died',
      LogKind.votedOut => '⚖️ $who was voted out',
      LogKind.revote => '⚖️ Tie: re-vote between ${l.seats.map(_name).join(' and ')}',
      LogKind.tie => '⚖️ Tie: nobody was voted out',
      LogKind.skipped => '⚖️ Nobody was voted out',
      LogKind.mayor => '${t.roleEmoji(Role.mayor)} $who revealed as ${t.roleTitle(Role.mayor)}',
      LogKind.whiteKill => '${t.stepName(NightStep.whiteWolf)} → $who',
      LogKind.whitePass => '${t.stepName(NightStep.whiteWolf)} chose no one',
      LogKind.killerKill => '${t.stepName(NightStep.serialKiller)} → $who',
      LogKind.turned => '${t.roleEmoji(Role.cursed)} $who ${t.turnedLog}',
      LogKind.hunterShot => '${t.roleEmoji(Role.hunter)} $who was shot by the ${t.roleTitle(Role.hunter)}',
    };
  }

  /// The revealed Mayor's reminder, while they live.
  Widget _mayorLine() {
    final m = _g.revealedMayor;
    if (m == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        '${t.roleEmoji(Role.mayor)} ${_name(m)} is the Mayor: their hand counts as two.',
        textAlign: TextAlign.center,
        style: TextStyle(color: t.highlight, fontSize: 17, fontWeight: FontWeight.w800),
      ),
    );
  }

  /// The silenced player's reminder, while they live.
  Widget _silenceLine() {
    final s = _g.silenced;
    if (s == null || !_g.players[s].alive) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        '🤐 ${_name(s)} may not speak today.',
        textAlign: TextAlign.center,
        style: TextStyle(color: t.highlight, fontSize: 17, fontWeight: FontWeight.w800),
      ),
    );
  }

  /// Everyone's role and who is alive, for the narrator's eyes only.
  /// The rule book, over the current screen; the game waits underneath.
  void _openRules() {
    final theme = t;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => WThemeScope(theme: theme, child: const RulesScreen())),
    );
  }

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
              for (final (i, p) in _g.players.indexed)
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
                            Text(_roleText(p), style: TextStyle(color: t.teamTextColor(p.team), fontSize: 15, fontWeight: FontWeight.w800)),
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
              if (_g.log.any((b) => b.lines.isNotEmpty)) ...[
                const SizedBox(height: 14),
                Text('Night log', key: const Key('ww_log'), style: TextStyle(color: theme.highlight, fontSize: 18, fontWeight: FontWeight.w900)),
                for (final b in _g.log.reversed)
                  if (b.lines.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 4),
                      child: Text(
                        b.night ? 'Night ${b.number}' : 'Day ${b.number}',
                        style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w900),
                      ),
                    ),
                    for (final l in b.lines)
                      Padding(
                        padding: const EdgeInsets.only(left: 10, bottom: 3),
                        child: Text(_logLine(l), style: const TextStyle(color: Colors.white, fontSize: 15)),
                      ),
                  ],
              ],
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

  String _name(int seat) => _g.players[seat].name;

  /// On the night after the Cursed turned, the wolf turn's line telling the
  /// narrator to tap them on the shoulder.
  List<Widget> _turnedReminder() {
    final turned = _g.newlyTurned;
    if (turned == null) return const [];
    return [
      const SizedBox(height: 12),
      Text(
        "Tap ${_name(turned)} on the shoulder: they've ${t.turnedTail}.",
        key: const Key('ww_turned'),
        textAlign: TextAlign.center,
        style: TextStyle(color: t.teamText[Team.wolves] ?? t.accent, fontSize: 17, fontWeight: FontWeight.w800),
      ),
    ];
  }

  /// A player's role for the notebook and end screen, with a Cursed's turn.
  String _roleText(WPlayer p) =>
      '${t.roleTitle(p.role)}${p.turnedNight != null ? ' → turned night ${p.turnedNight}' : ''}';

  String _withRole(int seat) => widget.options.revealOnDeath
      ? ' They were the ${t.roleEmoji(_g.players[seat].role)} ${t.roleTitle(_g.players[seat].role)}.'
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

  /// One button per seat in [seats]. Groups of more than 12 get two
  /// columns, so the narrator scrolls less.
  Widget _picks(List<int> seats, void Function(int) onPick) {
    Widget button(int s) => SizedBox(
      height: 52,
      child: OutlinedButton(
        key: Key('ww_pick_$s'),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: const BorderSide(color: Color(0x66FFFFFF)),
          backgroundColor: const Color(0x18FFFFFF),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        onPressed: () => onPick(s),
        child: Text(_name(s), maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );

    final columns = _g.players.length > 12 ? 2 : 1;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        children: [
          for (var i = 0; i < seats.length; i += columns)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  for (var j = i; j < i + columns; j++) ...[
                    if (j > i) const SizedBox(width: 8),
                    Expanded(child: j < seats.length ? button(seats[j]) : const SizedBox.shrink()),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// The Mayor reveal button, while the Mayor may still reveal.
  Widget _mayorButton() => !_g.canRevealMayor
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
                _tap(const Tap.mayor());
                Sound.play(Sfx.levelup, volume: 0.6);
                setState(() {});
                _progress();
              },
              child: Text('${t.roleEmoji(Role.mayor)} Mayor reveals'),
            ),
          ),
        );

  /// A quiet full-width text button.
  Widget _quiet(String key, String label, VoidCallback onTap) => SizedBox(
    width: double.infinity,
    height: 52,
    child: TextButton(
      key: Key(key),
      style: TextButton.styleFrom(
        foregroundColor: Colors.white70,
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      onPressed: onTap,
      child: Text(label),
    ),
  );

  /// Small and set apart, so it isn't tapped instead of a pick.
  Widget _undoButton() => TextButton(
    key: const Key('ww_undo'),
    style: TextButton.styleFrom(
      foregroundColor: Colors.white60,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      shape: const StadiumBorder(side: BorderSide(color: Color(0x33FFFFFF))),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    ),
    onPressed: _undo,
    child: Text('↶ Undo: ${_undoLabel(_g.taps.last)}'),
  );

  String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  Widget _body() {
    switch (_view) {
      case HostView.announce:
        return Column(
          children: [
            const Text('📜', style: TextStyle(fontSize: 64)),
            _say('This game has: ${_roleList()}.', hint: 'Read this out before the first night.'),
            _next(() => _go(HostView.nightIntro)),
          ],
        );
      case HostView.nightIntro:
        return Column(
          children: [
            const Text('🌙', style: TextStyle(fontSize: 64)),
            _say(
              'Everyone, close your eyes.',
              hint: 'Night ${_g.night}. Wait until every eye is shut.',
            ),
            _next(() => _go(HostView.nightStep)),
          ],
        );
      case HostView.nightStep:
        final step = _g.step!;
        if (_g.stepRoleDead || _g.stepNoShots || _g.stepNoTargets) {
          return Column(
            children: [
              _say(
                _stepLine(step),
                hint: _g.stepRoleDead
                    ? 'The ${_roleName(step)} is dead. Pretend to wait so nobody can tell.'
                    : _g.stepNoTargets
                    ? (step == NightStep.whiteWolf
                          ? 'No other werewolves are left to kill. Pretend to wait so nobody can tell.'
                          : 'Only werewolves are left, so there is no one to kill. Pretend to wait so nobody can tell.')
                    : 'The ${_roleName(step)} has no shots left. Pretend to wait so nobody can tell.',
              ),
              ..._turnedReminder(),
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
            ..._turnedReminder(),
            _picks(_g.choices, _nightPick),
            if (_g.stepCanPass)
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
                  child: Text(step == NightStep.whiteWolf ? 'No one tonight' : 'No shot tonight'),
                ),
              ),
          ],
        );
      case HostView.seerAnswer:
        final wolf = _g.seerSawWolf ?? false;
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
            _next(() => _go(HostView.closeEyes)),
          ],
        );
      case HostView.closeEyes:
        return Column(
          children: [
            _say('${_roleName(_closing!)}, close your eyes.'),
            _next(_afterClose),
          ],
        );
      case HostView.wake:
        return Column(
          children: [
            const Text('☀️', style: TextStyle(fontSize: 64)),
            _say('Everyone, wake up!'),
            _next(() {
              Sound.play(
                _g.lastDeaths.isEmpty ? Sfx.success : Sfx.scare,
                volume: 0.7,
              );
              _go(HostView.news);
            }),
          ],
        );
      case HostView.news:
        final dead = _g.lastDeaths;
        return Column(
          children: [
            Text(
              dead.isEmpty ? '🛡️' : '💀',
              style: const TextStyle(fontSize: 64),
            ),
            _say(
              dead.isEmpty
                  ? 'Nobody died last night!'
                  : 'Last night, ${dead.map(_name).join(' and ')} ${dead.length > 1 ? 'were' : 'was'} killed.${dead.map(_withRole).join()}',
            ),
            if (_g.silenced != null) ...[
              const SizedBox(height: 18),
              const Text('🤐', style: TextStyle(fontSize: 48)),
              _say('${_name(_g.silenced!)} may not speak today.', hint: 'They can still vote.'),
            ],
            _next(_finishNews),
          ],
        );
      case HostView.hunter:
        final h = _g.hunter!;
        return Column(
          children: [
            const Text('🏹', style: TextStyle(fontSize: 64)),
            _say(
              '${_name(h)} was the Hunter! Hunter, choose who to shoot.',
              hint: 'Tap who the Hunter points at.',
            ),
            _picks(_g.choices, _shoot),
          ],
        );
      case HostView.shot:
        final s = _g.lastDeaths.first;
        return Column(
          children: [
            const Text('💥', style: TextStyle(fontSize: 64)),
            _say('${_name(s)} was shot.${_withRole(s)}'),
            _next(_follow),
          ],
        );
      case HostView.talk:
        return Column(
          children: [
            _say(
              t.talkLine,
              hint: 'Day $_day. Everyone can talk now.',
            ),
            _silenceLine(),
            if (_g.revealedMayor != null) ...[
              const SizedBox(height: 14),
              _say('${_name(_g.revealedMayor!)} is the Mayor!'),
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
                    onPressed: () => _go(HostView.vote),
                    icon: const Icon(Icons.how_to_vote),
                    label: const Text('Vote now'),
                  ),
                ),
              ],
            ),
            _mayorButton(),
          ],
        );
      case HostView.vote:
        return Column(
          children: [
            _say(
              'Raise your hands: who should be voted out?',
              hint: 'Tap the player with the most hands.',
            ),
            _silenceLine(),
            _mayorLine(),
            _mayorButton(),
            _picks(_g.choices, _vote),
            _quiet('ww_tie', "It's a tie", () {
              _tied.clear();
              _go(HostView.tiePick);
            }),
            _quiet('ww_no_one', 'Skip: nobody is out', () => _vote(null)),
          ],
        );
      case HostView.tiePick:
        return Column(
          children: [
            _say('Who tied?', hint: 'Tap everyone who has the most hands.'),
            const SizedBox(height: 16),
            for (final s in _g.choices)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    key: Key('ww_tied_$s'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: _tied.contains(s) ? t.accent.withValues(alpha: 0.35) : const Color(0x18FFFFFF),
                      side: const BorderSide(color: Color(0x66FFFFFF)),
                      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    onPressed: () => setState(() => _tied.contains(s) ? _tied.remove(s) : _tied.add(s)),
                    icon: Icon(_tied.contains(s) ? Icons.check_box : Icons.check_box_outline_blank),
                    label: Text(_name(s)),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                key: const Key('ww_revote'),
                style: FilledButton.styleFrom(backgroundColor: t.accent),
                onPressed: _tied.length >= 2
                    ? () {
                        _tap(Tap.revote(_tied.toList()..sort()));
                        _go(HostView.revote);
                      }
                    : null,
                icon: const Icon(Icons.how_to_vote),
                label: const Text('Re-vote'),
              ),
            ),
            _quiet('ww_no_one', 'Nobody is out', () {
              _tap(const Tap.tie());
              _tieEnd = 'tie';
              Sound.play(Sfx.select, volume: 0.7);
              _go(HostView.voted);
            }),
            _quiet('ww_tie_back', 'Back to the vote', () {
              _tied.clear();
              _go(HostView.vote);
            }),
          ],
        );
      case HostView.revote:
        return Column(
          children: [
            _say(
              'Vote again: ${_g.choices.map(_name).join(' or ')}?',
              hint: 'Only the tied players. Tap who has the most hands.',
            ),
            _silenceLine(),
            _mayorLine(),
            _mayorButton(),
            _picks(_g.choices, _vote),
            _quiet('ww_still_tie', 'Still a tie: nobody is out', () => _vote(null, stillTie: true)),
          ],
        );
      case HostView.lastWords:
        final out = _g.lastDeaths.first;
        return Column(
          children: [
            const Text('🗣️', style: TextStyle(fontSize: 64)),
            _say('${_name(out)}, any last words?', hint: 'Let them speak before their role is shown.'),
            const SizedBox(height: 18),
            Text(
              _clock(_wordsLeft),
              key: const Key('ww_words_timer'),
              style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('ww_words_more'),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(0, 52)),
                    onPressed: () => setState(() => _wordsLeft += 10),
                    icon: const Icon(Icons.add),
                    label: const Text('10 s'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('ww_words_skip'),
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 52), backgroundColor: t.accent),
                    onPressed: () => _go(HostView.voted),
                    icon: const Icon(Icons.check),
                    label: const Text('Done'),
                  ),
                ),
              ],
            ),
          ],
        );
      case HostView.voted:
        final out = _g.lastDeaths;
        return Column(
          children: [
            Text(
              out.isEmpty ? '🤷' : '⚖️',
              style: const TextStyle(fontSize: 64),
            ),
            _say(
              out.isEmpty
                  ? switch (_tieEnd) {
                      'still' => 'Still a tie, so nobody is voted out today.',
                      'tie' => "It's a tie, so nobody is voted out today.",
                      _ => 'Nobody was voted out today.',
                    }
                  : '${_name(out.first)} was voted out.${_withRole(out.first)}',
            ),
            _next(_follow),
          ],
        );
      case HostView.over:
        return _over();
    }
  }

  Widget _over() {
    final w = _g.winner!;
    final tanner = _g.players.where((p) => p.role == Role.tanner).firstOrNull;
    final (emoji, line, color) = switch (w) {
      Winner.village => ('🎉', t.winVillage, t.teamTextColor(Team.village)),
      Winner.wolves => (t.roleEmoji(Role.werewolf), t.winWolves, t.teamText[Team.wolves] ?? t.accent),
      Winner.whiteWerewolf => (t.roleEmoji(Role.whiteWerewolf), 'The White Werewolf wins alone!', t.teamTextColor(Team.wolves)),
      Winner.serialKiller => (t.roleEmoji(Role.serialKiller), 'The Serial Killer wins!', t.teamTextColor(Team.solo)),
      Winner.nobody => ('🪦', 'Nobody wins.', Colors.white70),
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
        for (final p in _g.players)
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
                  _roleText(p),
                  style: TextStyle(
                    color: t.teamTextColor(p.team),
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

  bool get _isDay => _view.isDay;

  @override
  Widget build(BuildContext context) {
    final alive = _g.players.where((p) => p.alive).length;
    return WSky(
      day: _isDay,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
        children: [
          if (_view != HostView.over)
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
                // Also on the left: the moon or sun is drawn in the right
                // corner in nearly the same colour.
                IconButton(
                  key: const Key('ww_rules'),
                  tooltip: 'Rules',
                  color: t.highlight,
                  icon: const Icon(Icons.help_outline),
                  onPressed: _openRules,
                ),
                Expanded(
                  child: Text(
                    _isDay ? 'Day $_day · $alive alive' : 'Night ${_g.night} · $alive alive',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white54, fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
                // Balances the two buttons on the left, so the title stays
                // centred.
                const SizedBox(width: 96),
              ],
            ),
          const SizedBox(height: 18),
          _body(),
          if (_g.taps.isNotEmpty) ...[
            const SizedBox(height: 28),
            Center(child: _undoButton()),
          ],
        ],
      ),
    );
  }
}
