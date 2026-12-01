import 'package:flutter/material.dart';

import '../../services/sound.dart';
import 'imposter_logic.dart';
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
      _Stage.reveal || _Stage.play => Center(child: iTitle('Pass the phone to ${_game!.players.first.name}')),
    };
    return PopScope(
      canPop: _stage == _Stage.setup,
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
