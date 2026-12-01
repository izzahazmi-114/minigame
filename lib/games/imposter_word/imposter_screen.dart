import 'package:flutter/material.dart';

import '../../services/sound.dart';
import 'imposter_logic.dart';
import 'imposter_play.dart';
import 'imposter_reveal.dart';
import 'imposter_setup.dart';
import 'imposter_style.dart';
import 'imposter_words.dart';

enum _Stage { setup, reveal, play }

/// Imposter Word on one phone: set up, pass the phone so everyone sees their
/// word, then give clues, talk and vote.
class ImposterWordScreen extends StatefulWidget {
  const ImposterWordScreen({super.key});

  @override
  State<ImposterWordScreen> createState() => _ImposterWordScreenState();
}

class _ImposterWordScreenState extends State<ImposterWordScreen> {
  _Stage _stage = _Stage.setup;
  final PairDeck _deck = PairDeck();
  List<String> _names = [];
  IpSetup? _setup;
  ImposterGame? _game;

  /// Points by name while the same group keeps playing.
  final Map<String, int> _scores = {};

  bool _asking = false;

  /// Back mid-game asks first; setup and a finished game can be left freely.
  Future<void> _askQuit() async {
    if (_asking) return;
    if (_game?.phase == IPhase.over && _stage == _Stage.play) {
      Navigator.of(context).pop();
      return;
    }
    _asking = true;
    final quit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quit this game?'),
        content: const Text('Everyone will lose their words and the game will end.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Keep playing')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Quit')),
        ],
      ),
    );
    _asking = false;
    if (quit == true && mounted) Navigator.of(context).pop();
  }

  void _start(List<String> names, IpSetup setup) {
    setState(() {
      _names = names;
      _setup = setup;
      _game = ImposterGame(names: names, setup: setup, pair: _deck.next(setup.lang, setup.packs));
      _stage = _Stage.reveal;
    });
    Sound.play(Sfx.shuffle);
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_stage) {
      _Stage.setup => ImposterSetup(onStart: _start, setup: _setup),
      _Stage.reveal => ImposterReveal(
        key: ObjectKey(_game),
        game: _game!,
        showRoles: _setup!.imposterKnows,
        onDone: () => setState(() => _stage = _Stage.play),
      ),
      _Stage.play => ImposterPlay(
        key: ObjectKey(_game),
        game: _game!,
        setup: _setup!,
        scores: _scores,
        onPlayAgain: () => _start(_names, _setup!),
        onNewPlayers: () => setState(() {
          _scores.clear();
          _stage = _Stage.setup;
        }),
      ),
    };
    return PopScope(
      canPop: _stage == _Stage.setup,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _askQuit();
      },
      child: Scaffold(
        backgroundColor: IColors.deep,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(_stage == _Stage.setup ? '' : 'Imposter Word'),
        ),
        extendBodyBehindAppBar: true,
        body: IBackground(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: kToolbarHeight),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}
