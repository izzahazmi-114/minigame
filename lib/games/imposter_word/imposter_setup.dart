import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/sound.dart';
import 'imposter_logic.dart';
import 'imposter_style.dart';
import 'imposter_words.dart';

const String _namesKey = 'imposter_word_names';

Future<List<String>> loadImposterNames() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_namesKey) ?? const [];
  } catch (_) {
    return const [];
  }
}

Future<void> saveImposterNames(List<String> names) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_namesKey, names);
  } catch (_) {
    // Names just won't be remembered.
  }
}

/// Players, words and options, chosen before each group's first game.
class ImposterSetup extends StatefulWidget {
  const ImposterSetup({super.key, required this.onStart, this.setup});

  final void Function(List<String> names, IpSetup setup) onStart;

  /// The last game's choices, kept for "New players".
  final IpSetup? setup;

  @override
  State<ImposterSetup> createState() => _ImposterSetupState();
}

class _ImposterSetupState extends State<ImposterSetup> {
  final List<String> _names = [];
  final TextEditingController _field = TextEditingController();
  late final IpSetup _setup = widget.setup ?? IpSetup();

  /// True once the group has chosen the imposter count (here, or in the
  /// last game's setup), so it stops following the group size.
  late bool _impChosen = widget.setup != null;
  String? _problem;
  String? _nameProblem;

  @override
  void initState() {
    super.initState();
    // Fitted only once the names are known, so the last game's choices
    // aren't reset against an empty list.
    loadImposterNames().then((saved) {
      if (!mounted || _names.isNotEmpty) return;
      setState(() {
        _names.addAll(saved.take(maxPlayers));
        _fitToPlayers();
      });
    });
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// Keeps the imposter count and the Blank allowed for this many players.
  void _fitToPlayers() {
    final n = _names.length.clamp(minPlayers, maxPlayers);
    if (!_impChosen) _setup.imposters = defaultImposters(n);
    if (_setup.imposters > maxImposters(n)) _setup.imposters = maxImposters(n);
    if (_names.length < minBlankPlayers) _setup.blank = false;
  }

  void _add() {
    final name = _field.text.trim();
    if (name.isEmpty) {
      setState(() => _nameProblem = 'Type a name first.');
      return;
    }
    setState(() {
      if (_names.any((n) => n.toLowerCase() == name.toLowerCase())) {
        _nameProblem = '$name is already playing. Use a different name.';
      } else if (_names.length >= maxPlayers) {
        _nameProblem = 'At most $maxPlayers players can play.';
      } else {
        _names.add(name);
        _nameProblem = null;
        _problem = null;
        _field.clear();
        _fitToPlayers();
      }
    });
    Sound.play(Sfx.tap, volume: 0.5);
  }

  void _remove(int i) {
    setState(() {
      _names.removeAt(i);
      _problem = null;
      _fitToPlayers();
    });
  }

  void _start() {
    final problem = _setup.problem(_names.length);
    if (problem != null) {
      setState(() => _problem = problem);
      Sound.play(Sfx.error, volume: 0.6);
      return;
    }
    saveImposterNames(_names);
    widget.onStart(List.of(_names), _setup);
  }

  Widget _stepper(
    String label,
    String value, {
    required Key minus,
    required Key plus,
    required VoidCallback? onMinus,
    required VoidCallback? onPlus,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.filledTonal(key: minus, onPressed: onMinus, icon: const Icon(Icons.remove)),
        SizedBox(
          width: 110,
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(color: IColors.cream, fontSize: 17, fontWeight: FontWeight.w900),
          ),
        ),
        IconButton.filledTonal(key: plus, onPressed: onPlus, icon: const Icon(Icons.add)),
      ],
    );
  }

  Widget _section(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Material(
      color: IColors.card,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(color: IColors.cream, fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    ),
  );

  Widget _chip({required Key key, required String label, required bool selected, required VoidCallback onTap}) =>
      ChoiceChip(
        key: key,
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        selected: selected,
        selectedColor: IColors.tealLight,
        onSelected: (_) => setState(onTap),
      );

  @override
  Widget build(BuildContext context) {
    final n = _names.length;
    final imps = _setup.imposters;
    final white = const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        iTitle('🎭 Imposter Word', size: 36),
        const SizedBox(height: 4),
        iHint('Type everyone who is playing.'),
        const SizedBox(height: 18),
        _section('Players', [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('iw_name_field'),
                  controller: _field,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 12,
                  style: const TextStyle(color: Colors.white, fontSize: 17),
                  decoration: const InputDecoration(
                    hintText: 'Name',
                    hintStyle: TextStyle(color: Colors.white38),
                    counterText: '',
                    filled: true,
                    fillColor: Color(0x22FFFFFF),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (_) => _add(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                key: const Key('iw_add'),
                onPressed: _add,
                icon: const Icon(Icons.person_add),
                iconSize: 26,
              ),
            ],
          ),
          if (_nameProblem != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _nameProblem!,
                key: const Key('iw_name_problem'),
                style: const TextStyle(color: IColors.problem, fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < n; i++)
                InputChip(
                  label: Text(_names[i], style: const TextStyle(fontWeight: FontWeight.w700)),
                  onDeleted: () => _remove(i),
                  deleteIcon: Icon(Icons.close, key: Key('iw_remove_$i'), size: 18),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text('$n players', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
        ]),
        _section('Words', [
          Text('Language', style: white),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final l in LangChoice.values)
                _chip(
                  key: Key('iw_lang_${l.name}'),
                  label: l.title,
                  selected: _setup.lang == l,
                  onTap: () => _setup.lang = l,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Packs', style: white),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final p in Pack.values)
                FilterChip(
                  key: Key('iw_pack_${p.name}'),
                  label: Text(p.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  selected: _setup.packs.contains(p),
                  selectedColor: IColors.tealLight,
                  onSelected: (on) => setState(() {
                    on ? _setup.packs.add(p) : _setup.packs.remove(p);
                    _problem = null;
                  }),
                ),
            ],
          ),
        ]),
        _section('Imposters', [
          if (n >= 7)
            _stepper(
              '🎭  Imposters',
              imps == 1 ? '1 imposter' : '$imps imposters',
              minus: const Key('iw_imp_minus'),
              plus: const Key('iw_imp_plus'),
              onMinus: imps > 1
                  ? () => setState(() {
                      _setup.imposters--;
                      _impChosen = true;
                    })
                  : null,
              onPlus: imps < maxImposters(n.clamp(minPlayers, maxPlayers))
                  ? () => setState(() {
                      _setup.imposters++;
                      _impChosen = true;
                    })
                  : null,
            )
          else
            Text(
              '1 imposter. With 7 or more players you can have 2.',
              style: const TextStyle(color: Colors.white70, fontSize: 15),
            ),
          SwitchListTile(
            key: const Key('iw_knows_toggle'),
            contentPadding: EdgeInsets.zero,
            value: _setup.imposterKnows,
            onChanged: (v) => setState(() => _setup.imposterKnows = v),
            title: Text('Imposter knows', style: white),
            subtitle: const Text(
              'Everyone sees if they are a civilian or the imposter. The imposter still gets the other word.',
              style: TextStyle(color: Colors.white60, fontSize: 13),
            ),
          ),
          SwitchListTile(
            key: const Key('iw_blank_toggle'),
            contentPadding: EdgeInsets.zero,
            value: _setup.blank,
            onChanged: n >= minBlankPlayers ? (v) => setState(() => _setup.blank = v) : null,
            title: Text('Add a Blank player', style: white),
            subtitle: Text(
              n >= minBlankPlayers
                  ? 'One player gets no word and knows it. If voted out, they can guess the word to win.'
                  : 'Needs at least $minBlankPlayers players.',
              style: const TextStyle(color: Colors.white60, fontSize: 13),
            ),
          ),
        ]),
        _section('Options', [
          _stepper(
            '⏱️  Talk time',
            '${_setup.talkMinutes} min',
            minus: const Key('iw_talk_minus'),
            plus: const Key('iw_talk_plus'),
            onMinus: _setup.talkMinutes > 1 ? () => setState(() => _setup.talkMinutes--) : null,
            onPlus: _setup.talkMinutes < 5 ? () => setState(() => _setup.talkMinutes++) : null,
          ),
        ]),
        if (_problem != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _problem!,
              key: const Key('iw_problem'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: IColors.problem, fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        IButton(
          key: const Key('iw_start'),
          label: 'Start the game',
          onPressed: _start,
          color: IColors.coral,
          icon: Icons.play_arrow_rounded,
        ),
      ],
    );
  }
}
