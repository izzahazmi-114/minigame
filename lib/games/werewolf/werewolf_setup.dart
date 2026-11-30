import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/sound.dart';
import 'werewolf_logic.dart';
import 'werewolf_style.dart';

/// Game options that aren't roles.
class WOptions {
  int talkMinutes = 3;
  bool revealOnDeath = true;
}

const String _namesKey = 'werewolf_names';

Future<List<String>> loadWerewolfNames() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_namesKey) ?? const [];
  } catch (_) {
    return const [];
  }
}

Future<void> saveWerewolfNames(List<String> names) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_namesKey, names);
  } catch (_) {
    // Names just won't be remembered.
  }
}

/// The narrator's setup: players, roles and options.
class WerewolfSetup extends StatefulWidget {
  const WerewolfSetup({
    super.key,
    required this.onStart,
    this.setup,
    this.options,
  });

  final void Function(List<String> names, RoleSetup setup, WOptions options)
  onStart;

  /// The last game's choices, kept for "New players".
  final RoleSetup? setup;
  final WOptions? options;

  @override
  State<WerewolfSetup> createState() => _WerewolfSetupState();
}

class _WerewolfSetupState extends State<WerewolfSetup> {
  final List<String> _names = [];
  final TextEditingController _field = TextEditingController();
  late final RoleSetup _setup = widget.setup ?? RoleSetup();
  late final WOptions _options = widget.options ?? WOptions();

  /// True once the narrator changes the werewolf count here. Coming back
  /// for new players starts from the default again.
  bool _wolvesChosen = false;
  String? _problem;

  /// A problem with the name just typed, shown under the name box.
  String? _nameProblem;

  @override
  void initState() {
    super.initState();
    loadWerewolfNames().then((saved) {
      if (!mounted || _names.isNotEmpty) return;
      setState(() {
        _names.addAll(saved.take(maxPlayers));
        _followWolves();
      });
    });
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _followWolves() {
    if (_wolvesChosen) return;
    _setup.wolves = defaultWolves(_names.length.clamp(minPlayers, maxPlayers));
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
        _followWolves();
      }
    });
    Sound.play(Sfx.tap, volume: 0.5);
  }

  void _remove(int i) {
    setState(() {
      _names.removeAt(i);
      _problem = null;
      _followWolves();
    });
  }

  void _start() {
    final problem = _setup.problem(_names.length);
    if (problem != null) {
      setState(() => _problem = problem);
      Sound.play(Sfx.error, volume: 0.6);
      return;
    }
    saveWerewolfNames(_names);
    widget.onStart(List.of(_names), _setup, _options);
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
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton.filledTonal(
          key: minus,
          onPressed: onMinus,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 120,
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: WColors.moon,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        IconButton.filledTonal(
          key: plus,
          onPressed: onPlus,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }

  Widget _roleSwitch(Role role, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      key: Key('ww_toggle_${role.name}'),
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: (v) => setState(() => onChanged(v)),
      secondary: RolePicture(role: role, height: 58),
      title: Text(
        role.title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: Text(
        role.power,
        style: const TextStyle(color: Colors.white60, fontSize: 13),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Material(
      color: WColors.card,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: WColors.moon,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final n = _names.length;
    final wolves = _setup.wolves;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        const Text(
          '🐺 Werewolf',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 38,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Narrator: type everyone who is playing (not you).',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 15),
        ),
        const SizedBox(height: 18),
        _section('Players', [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('ww_name_field'),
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
                key: const Key('ww_add'),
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
                key: const Key('ww_name_problem'),
                style: const TextStyle(
                  color: Color(0xFFFF8A80),
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < n; i++)
                InputChip(
                  label: Text(
                    _names[i],
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onDeleted: () => _remove(i),
                  deleteIcon: Icon(
                    Icons.close,
                    key: Key('ww_remove_$i'),
                    size: 18,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$n players',
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w700,
            ),
          ),
        ]),
        _section('Roles', [
          _stepper(
            '${roleEmoji(Role.werewolf)}  Werewolves',
            wolves == 1 ? '1 werewolf' : '$wolves werewolves',
            minus: const Key('ww_wolves_minus'),
            plus: const Key('ww_wolves_plus'),
            onMinus: wolves > 1
                ? () => setState(() {
                    _setup.wolves--;
                    _wolvesChosen = true;
                  })
                : null,
            onPlus: wolves < maxWolves(n.clamp(minPlayers, maxPlayers))
                ? () => setState(() {
                    _setup.wolves++;
                    _wolvesChosen = true;
                  })
                : null,
          ),
          _roleSwitch(Role.seer, _setup.seer, (v) => _setup.seer = v),
          _roleSwitch(Role.doctor, _setup.doctor, (v) => _setup.doctor = v),
          _roleSwitch(Role.hunter, _setup.hunter, (v) => _setup.hunter = v),
          _roleSwitch(Role.tanner, _setup.tanner, (v) => _setup.tanner = v),
          Text(
            'Everyone else is a ${roleEmoji(Role.villager)} Villager.',
            style: const TextStyle(color: Colors.white60),
          ),
        ]),
        _section('Options', [
          _stepper(
            '⏱️  Day talk',
            '${_options.talkMinutes} min',
            minus: const Key('ww_talk_minus'),
            plus: const Key('ww_talk_plus'),
            onMinus: _options.talkMinutes > 1
                ? () => setState(() => _options.talkMinutes--)
                : null,
            onPlus: _options.talkMinutes < 5
                ? () => setState(() => _options.talkMinutes++)
                : null,
          ),
          SwitchListTile(
            key: const Key('ww_reveal_toggle'),
            contentPadding: EdgeInsets.zero,
            value: _options.revealOnDeath,
            onChanged: (v) => setState(() => _options.revealOnDeath = v),
            title: const Text(
              'Reveal role when someone dies',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ]),
        if (_problem != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _problem!,
              key: const Key('ww_problem'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFFF8A80),
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        WButton(
          key: const Key('ww_start'),
          label: 'Start the game',
          onPressed: _start,
          color: WColors.blood,
          icon: Icons.nightlight_round,
        ),
      ],
    );
  }
}
