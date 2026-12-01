import 'package:flutter/material.dart';

import '../../services/sound.dart';
import 'werewolf_logic.dart';
import 'werewolf_play.dart';
import 'werewolf_reveal.dart';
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

  /// Back mid-game asks first; setup and a finished game can be left freely.
  Future<void> _askQuit() async {
    if (_asking) return;
    if (_game?.phase == WPhase.over && _stage == _Stage.play) {
      Navigator.of(context).pop();
      return;
    }
    _asking = true;
    final quit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quit this game?'),
        content: const Text(
          'Everyone will lose their roles and the game will end.',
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
    if (quit == true && mounted) Navigator.of(context).pop();
  }

  void _start(List<String> names, RoleSetup setup, WOptions options) {
    setState(() {
      _names = names;
      _setup = setup;
      _options = options;
      _game = WerewolfGame(
        names: names,
        setup: setup,
        skipDeadRoles: options.revealOnDeath,
      );
      _stage = _Stage.reveal;
    });
    Sound.play(Sfx.shuffle);
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_stage) {
      _Stage.setup => WerewolfSetup(
        onStart: _start,
        setup: _setup,
        options: _options,
      ),
      _Stage.reveal => WerewolfReveal(
        game: _game!,
        onDone: () => setState(() => _stage = _Stage.play),
      ),
      _Stage.play => WerewolfPlay(
        key: ObjectKey(_game),
        game: _game!,
        options: _options!,
        onPlayAgain: () => _start(_names, _setup!, _options!),
        onNewPlayers: () => setState(() => _stage = _Stage.setup),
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
