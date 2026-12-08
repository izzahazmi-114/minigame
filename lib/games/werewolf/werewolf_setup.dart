import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/sound.dart';
import 'werewolf_logic.dart';
import 'werewolf_rules.dart';
import 'werewolf_style.dart';
import 'werewolf_suggestions.dart';
import 'werewolf_theme.dart';

/// Game options that aren't roles.
class WOptions {
  WOptions();

  factory WOptions.fromJson(Map<String, Object?> j) => WOptions()
    ..talkMinutes = j['talkMinutes'] as int
    ..revealOnDeath = j['revealOnDeath'] as bool
    ..announceRoles = j['announceRoles'] as bool
    ..lastWords = j['lastWords'] as int;

  int talkMinutes = 3;
  bool revealOnDeath = true;

  /// The narrator reads out which roles are in the game before night 1.
  bool announceRoles = false;

  /// Seconds for a voted-out player's last words; 0 is off.
  int lastWords = 30;

  static const List<int> lastWordsChoices = [0, 15, 30, 60];

  Map<String, Object?> toJson() => {
    'talkMinutes': talkMinutes,
    'revealOnDeath': revealOnDeath,
    'announceRoles': announceRoles,
    'lastWords': lastWords,
  };
}

Future<List<String>> loadWerewolfNames([String key = 'werewolf_names']) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(key) ?? const [];
  } catch (_) {
    return const [];
  }
}

Future<void> saveWerewolfNames(List<String> names, [String key = 'werewolf_names']) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, names);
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
  late final WTheme _theme = WThemeScope.read(context);
  late final RoleSetup _setup = widget.setup ?? _theme.newSetup();
  late final WOptions _options = widget.options ?? (WOptions()..announceRoles = _theme.announceByDefault);

  /// True once the narrator changes the werewolf count here. Coming back
  /// for new players starts from the default again.
  bool _wolvesChosen = false;
  String? _problem;

  /// A problem with the name just typed, shown under the name box.
  String? _nameProblem;

  @override
  void initState() {
    super.initState();
    _followWolves();
    loadWerewolfNames(_theme.namesKey).then((saved) {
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

  /// The smallest werewolf team: room for its special roles plus one plain
  /// member (Mafia), as long as the team stays under half the players.
  int get _fewestWolves {
    final n = _names.length.clamp(minPlayers, maxPlayers);
    return min(_setup.wolfSpecials.length + 1, maxWolves(n));
  }

  /// While the setup is suggested, the roles and count follow the group
  /// size. Otherwise, until the host picks a count, it follows the group
  /// size; it never drops below [_fewestWolves].
  void _followWolves() {
    final n = _names.length.clamp(minPlayers, maxPlayers);
    if (_setup.suggested) {
      _setup.useRoles(_theme.suggest(n));
      return;
    }
    if (!_wolvesChosen) _setup.wolves = defaultWolves(n);
    _setup.wolves = max(_setup.wolves, _fewestWolves).clamp(1, maxWolves(n));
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
    final problem = _setup.problem(_names.length, one: _theme.teamOne, many: _theme.teamMany);
    if (problem != null) {
      setState(() => _problem = problem);
      Sound.play(Sfx.error, volume: 0.6);
      return;
    }
    saveWerewolfNames(_names, _theme.namesKey);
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
            style: TextStyle(
              color: _theme.highlight,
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

  /// Moves last words one choice down or up, or null at the end.
  VoidCallback? _wordsStep(int by) {
    const c = WOptions.lastWordsChoices;
    final i = c.indexOf(_options.lastWords) + by;
    if (i < 0 || i >= c.length) return null;
    return () => setState(() => _options.lastWords = c[i]);
  }

  void _openSuggestions() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => WThemeScope(
        theme: _theme,
        child: SuggestionsScreen(players: _names.length >= minPlayers ? _names.length : null),
      ),
    ),
  );

  /// The suggested roles for [players] in emoji: "🐺2 🔮 🩺 🏹".
  String _suggestionLine(int players) {
    final s = _theme.suggest(players);
    final roles = {...s.wolfSpecials, ...s.specials};
    return [
      '${_theme.roleEmoji(Role.werewolf)}${s.wolves}',
      for (final r in _theme.toggles)
        if (roles.contains(r)) _theme.roleEmoji(r),
    ].join(' ');
  }

  bool _isOn(Role r) => switch (r) {
    Role.seer => _setup.seer,
    Role.doctor => _setup.doctor,
    Role.hunter => _setup.hunter,
    Role.tanner => _setup.tanner,
    Role.godfather => _setup.godfather,
    Role.silencer => _setup.silencer,
    Role.vigilante => _setup.vigilante,
    Role.bodyguard => _setup.bodyguard,
    Role.mayor => _setup.mayor,
    Role.whiteWerewolf => _setup.whiteWerewolf,
    Role.serialKiller => _setup.serialKiller,
    Role.cursed => _setup.cursed,
    Role.werewolf || Role.villager => true,
  };

  void _turn(Role r, bool on) {
    _setup.suggested = false;
    switch (r) {
      case Role.seer:
        _setup.seer = on;
      case Role.doctor:
        _setup.doctor = on;
      case Role.hunter:
        _setup.hunter = on;
      case Role.tanner:
        _setup.tanner = on;
      case Role.godfather:
        _setup.godfather = on;
        _followWolves();
      case Role.silencer:
        _setup.silencer = on;
        _followWolves();
      case Role.vigilante:
        _setup.vigilante = on;
      case Role.bodyguard:
        _setup.bodyguard = on;
      case Role.mayor:
        _setup.mayor = on;
      case Role.whiteWerewolf:
        _setup.whiteWerewolf = on;
        _followWolves();
      case Role.serialKiller:
        _setup.serialKiller = on;
      case Role.cursed:
        _setup.cursed = on;
      case Role.werewolf || Role.villager:
        break;
    }
  }

  Widget _roleSwitch(Role role, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      key: Key('ww_toggle_${role.name}'),
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: (v) => setState(() => onChanged(v)),
      secondary: RolePicture(role: role, height: 58),
      title: Text(
        _theme.roleTitle(role),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: Text(
        _theme.rolePower(role),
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
              style: TextStyle(
                color: _theme.highlight,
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
        Wrap(
          alignment: WrapAlignment.end,
          children: [
            TextButton(
              key: const Key('ww_suggestions_setup'),
              style: TextButton.styleFrom(foregroundColor: _theme.highlight),
              onPressed: _openSuggestions,
              child: const Text('🃏 Suggested roles', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
            TextButton(
              key: const Key('ww_rules_setup'),
              style: TextButton.styleFrom(foregroundColor: _theme.highlight),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => WThemeScope(theme: _theme, child: const RulesScreen())),
              ),
              child: const Text('❔ Rules', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
        Text(
          '${_theme.headerEmoji} ${_theme.title}',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 38,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${_theme.hostTitle}: type everyone who is playing (not you).',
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
          if (n >= minPlayers) ...[
            const SizedBox(height: 8),
            GestureDetector(
              key: const Key('ww_suggestion'),
              onTap: _openSuggestions,
              child: Text(
                'Suggested for $n players: ${_suggestionLine(n)}  ›',
                style: TextStyle(color: _theme.highlight, fontWeight: FontWeight.w700),
              ),
            ),
            if (!_setup.suggested)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('ww_suggest'),
                  style: TextButton.styleFrom(foregroundColor: _theme.highlight, padding: EdgeInsets.zero),
                  onPressed: () => setState(() {
                    _setup.suggested = true;
                    _wolvesChosen = false;
                    _problem = null;
                    _followWolves();
                  }),
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: const Text('Use suggested roles', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
          ],
        ]),
        _section('Roles', [
          _stepper(
            '${_theme.roleEmoji(Role.werewolf)}  ${_theme.stepName(NightStep.wolves)}',
            _theme.teamCount(wolves),
            minus: const Key('ww_wolves_minus'),
            plus: const Key('ww_wolves_plus'),
            onMinus: wolves > _fewestWolves
                ? () => setState(() {
                    _setup.wolves--;
                    _wolvesChosen = true;
                    _setup.suggested = false;
                  })
                : null,
            onPlus: wolves < maxWolves(n.clamp(minPlayers, maxPlayers))
                ? () => setState(() {
                    _setup.wolves++;
                    _wolvesChosen = true;
                    _setup.suggested = false;
                  })
                : null,
          ),
          for (final r in _theme.toggles) ...[
            _roleSwitch(r, _isOn(r), (v) => _turn(r, v)),
            if (r == Role.vigilante && _setup.vigilante)
              _stepper(
                '${_theme.roleEmoji(Role.vigilante)}  Shots',
                _setup.vigilanteShots == 1 ? '1 shot' : '${_setup.vigilanteShots} shots',
                minus: const Key('ww_shots_minus'),
                plus: const Key('ww_shots_plus'),
                onMinus: _setup.vigilanteShots > 1 ? () => setState(() => _setup.vigilanteShots--) : null,
                onPlus: _setup.vigilanteShots < 2 ? () => setState(() => _setup.vigilanteShots++) : null,
              ),
          ],
          Text(
            'Everyone else is a ${_theme.roleEmoji(Role.villager)} ${_theme.roleTitle(Role.villager)}.',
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
          SwitchListTile(
            key: const Key('ww_announce_toggle'),
            contentPadding: EdgeInsets.zero,
            value: _options.announceRoles,
            onChanged: (v) => setState(() => _options.announceRoles = v),
            title: const Text(
              'Announce roles at the start',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Read out which roles are in the game before the first night.',
              style: TextStyle(color: Colors.white60, fontSize: 13),
            ),
          ),
          _stepper(
            '🗣️  Last words',
            _options.lastWords == 0 ? 'Off' : '${_options.lastWords} s',
            minus: const Key('ww_words_minus'),
            plus: const Key('ww_words_plus'),
            onMinus: _wordsStep(-1),
            onPlus: _wordsStep(1),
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
          color: _theme.accent,
          icon: Icons.nightlight_round,
        ),
      ],
    );
  }
}
