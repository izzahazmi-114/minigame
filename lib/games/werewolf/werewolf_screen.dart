import 'package:flutter/material.dart';

import '../../services/sound.dart';
import 'werewolf_logic.dart';
import 'werewolf_play.dart';
import 'werewolf_reveal.dart';
import 'werewolf_save.dart';
import 'werewolf_setup.dart';
import 'werewolf_style.dart';
import 'werewolf_theme.dart';

enum _Stage { setup, reveal, play }

/// Werewolf on one phone: the narrator sets up, the phone goes round so
/// everyone sees their role, then the narrator runs the nights and days.
class WerewolfScreen extends StatefulWidget {
  const WerewolfScreen({super.key, this.theme = WTheme.werewolf});

  /// Werewolf by default; Mafia passes its own.
  final WTheme theme;

  @override
  State<WerewolfScreen> createState() => _WerewolfScreenState();
}

class _WerewolfScreenState extends State<WerewolfScreen> {
  _Stage _stage = _Stage.setup;
  List<String> _names = [];
  RoleSetup? _setup;
  WOptions? _options;
  WerewolfGame? _game;
  bool _asking = false;

  /// An unfinished game the host can pick up, offered on the setup stage.
  WSave? _save;

  /// Where the reveal and play screens open: the start, or a resumed save.
  int _revealIndex = 0;
  List<HostSpot> _spots = const [];
  HostSpot? _spot;

  /// Bumped for each new or resumed game, so the play screen starts afresh,
  /// but not when undo replaces the game.
  int _playKey = 0;

  String get _saveKey => widget.theme.saveKey;

  @override
  void initState() {
    super.initState();
    loadWerewolfGame(_saveKey).then((save) {
      if (mounted && _game == null) setState(() => _save = save);
    });
  }

  /// Set once the host leaves the game. The screen still shows while it
  /// closes, and a timer running out then mustn't save the game again.
  bool _left = false;

  /// Saves the game as it stands, to pick up later.
  void _write({bool revealing = false, int revealIndex = 0, List<HostSpot> spots = const [], HostSpot? spot}) {
    if (_left) return;
    final g = _game!;
    saveWerewolfGame(
      _saveKey,
      WSave(
        names: _names,
        roles: g.dealtRoles,
        setup: _setup!,
        options: _options!,
        revealing: revealing,
        revealIndex: revealIndex,
        taps: List.of(g.taps),
        spots: spots,
        spot: spot,
      ),
    );
  }

  void _clear() {
    clearWerewolfGame(_saveKey);
    _save = null;
  }

  /// Back mid-game asks first; setup and a finished game can be left freely.
  Future<void> _askQuit() async {
    if (_asking) return;
    if (_game?.phase == WPhase.over && _stage == _Stage.play) {
      _left = true;
      _clear();
      Navigator.of(context).pop();
      return;
    }
    _asking = true;
    final quit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quit this game?'),
        content: const Text(
          "Everyone will lose their roles and the game can't be continued.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep playing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Quit'),
          ),
        ],
      ),
    );
    _asking = false;
    if (quit == true && mounted) {
      _left = true;
      _clear();
      Navigator.of(context).pop();
    }
  }

  void _start(List<String> names, RoleSetup setup, WOptions options) {
    _clear();
    setState(() {
      _names = names;
      _setup = setup;
      _options = options;
      _game = WerewolfGame(
        names: names,
        setup: setup,
        skipDeadRoles: options.revealOnDeath,
      );
      _revealIndex = 0;
      _spots = const [];
      _spot = null;
      _playKey++;
      _stage = _Stage.reveal;
    });
    _write(revealing: true);
    Sound.play(Sfx.shuffle);
  }

  void _continue() {
    final save = _save!;
    setState(() {
      _names = save.names;
      _setup = save.setup;
      _options = save.options;
      _game = save.game();
      _revealIndex = save.revealIndex;
      _spots = save.spots;
      _spot = save.spot;
      _playKey++;
      _save = null;
      _stage = save.revealing ? _Stage.reveal : _Stage.play;
    });
  }

  void _startNew() => setState(_clear);

  void _revealed() {
    setState(() => _stage = _Stage.play);
    _write();
  }

  void _played(WerewolfGame game, List<HostSpot> spots, HostSpot spot) {
    _game = game;
    _write(spots: spots, spot: spot);
  }

  void _newPlayers() {
    _clear();
    setState(() => _stage = _Stage.setup);
  }

  /// 'Night 2', 'Day 1', …: where the saved game stopped.
  String _when(WSave save) {
    if (save.revealing) return 'Roles being dealt';
    final game = save.game();
    if (game.winner != null) return 'Game over';
    final spot = save.spot;
    if (spot != null && spot.view.isDay) return 'Day ${spot.day}';
    return 'Night ${game.night}';
  }

  Widget _resumeCard(WSave save) => Padding(
    key: const Key('ww_resume'),
    padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: widget.theme.highlight.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Text(
            'Unfinished game · ${_when(save)} · ${save.names.length} players',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('ww_start_new'),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white70),
                  onPressed: _startNew,
                  child: const Text('Start new'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  key: const Key('ww_continue'),
                  style: FilledButton.styleFrom(backgroundColor: widget.theme.accent),
                  onPressed: _continue,
                  child: const Text('Continue'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final save = _save;
    final body = switch (_stage) {
      _Stage.setup => Column(
        children: [
          if (save != null) _resumeCard(save),
          Expanded(
            child: WerewolfSetup(
              onStart: _start,
              setup: _setup,
              options: _options,
            ),
          ),
        ],
      ),
      _Stage.reveal => WerewolfReveal(
        game: _game!,
        startIndex: _revealIndex,
        onProgress: (i) => _write(revealing: true, revealIndex: i),
        onDone: _revealed,
      ),
      _Stage.play => WerewolfPlay(
        key: ValueKey(_playKey),
        game: _game!,
        options: _options!,
        spots: _spots,
        spot: _spot,
        onProgress: _played,
        onPlayAgain: () => _start(_names, _setup!, _options!),
        onNewPlayers: _newPlayers,
      ),
    };
    return WThemeScope(
      theme: widget.theme,
      child: PopScope(
        canPop: _stage == _Stage.setup,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _askQuit();
        },
        child: Scaffold(
          backgroundColor: widget.theme.nightSky[1],
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            elevation: 0,
            title: Text(_names.isEmpty ? '' : widget.theme.title),
          ),
          extendBodyBehindAppBar: true,
          // The sky runs behind the app bar; the content starts below it.
          body: WSky(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: kToolbarHeight),
                child: body,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
