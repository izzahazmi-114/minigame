import 'package:flutter/material.dart';

import '../../services/sound.dart';
import 'werewolf_logic.dart';
import 'werewolf_setup.dart';
import 'werewolf_style.dart';

enum _Stage { setup, reveal, play }

/// Werewolf on one phone: the narrator sets up, the phone goes round so
/// everyone sees their role, then the narrator runs the nights and days.
class WerewolfScreen extends StatefulWidget {
  const WerewolfScreen({super.key});

  @override
  State<WerewolfScreen> createState() => _WerewolfScreenState();
}

class _WerewolfScreenState extends State<WerewolfScreen> {
  _Stage _stage = _Stage.setup;
  List<String> _names = [];
  RoleSetup? _setup;
  WOptions? _options;
  WerewolfGame? _game;

  void _start(List<String> names, RoleSetup setup, WOptions options) {
    setState(() {
      _names = names;
      _setup = setup;
      _options = options;
      _game = WerewolfGame(names: names, setup: setup);
      _stage = _Stage.reveal;
    });
    Sound.play(Sfx.shuffle);
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_stage) {
      _Stage.setup => WerewolfSetup(onStart: _start, setup: _setup, options: _options),
      _Stage.reveal => Center(
        child: Text('Pass the phone to ${_game!.players.first.name}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
      ),
      _Stage.play => const SizedBox(),
    };
    return Scaffold(
      backgroundColor: WColors.night,
      appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0, title: Text(_names.isEmpty ? '' : 'Werewolf')),
      extendBodyBehindAppBar: true,
      // The sky runs behind the app bar; the content starts below it.
      body: WSky(
        child: SafeArea(
          child: Padding(padding: const EdgeInsets.only(top: kToolbarHeight), child: body),
        ),
      ),
    );
  }
}
