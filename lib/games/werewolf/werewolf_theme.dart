import 'package:flutter/material.dart';

import 'werewolf_logic.dart';
import 'werewolf_style.dart';

/// Every word, picture and colour a hidden-role game shows, so the same
/// engine and screens can be Werewolf or Mafia.
class WTheme {
  const WTheme({
    required this.title,
    required this.headerEmoji,
    required this.host,
    required this.namesKey,
    required this.saveKey,
    required this.toggles,
    required this.newSetup,
    required this.suggest,
    required this.titles,
    required this.powers,
    required this.emojis,
    required this.art,
    required this.teams,
    required this.teamOne,
    required this.teamMany,
    required this.stepNames,
    required this.stepLines,
    required this.checkYes,
    required this.checkNo,
    required this.checkHint,
    required this.talkLine,
    required this.winVillage,
    required this.winWolves,
    required this.packIntro,
    required this.packAlone,
    required this.turnedTail,
    required this.turnedLog,
    required this.nightSky,
    required this.daySky,
    required this.highlight,
    required this.accent,
    required this.city,
    this.artAspect = 210 / 374,
    this.teamText = const {},
    this.sheet = const Color(0xFF14183A),
    this.announceByDefault = false,
    this.howToPlay = const [],
    this.roleGroups = const [],
    this.roleRules = const {},
    this.rolesNote = '',
  });

  final String title;
  final String headerEmoji;

  /// The non-player who reads from the phone: 'narrator' or 'host'.
  final String host;
  final String namesKey;

  /// Where an unfinished game is kept.
  final String saveKey;

  /// The role switches shown in setup, in order.
  final List<Role> toggles;
  final RoleSetup Function() newSetup;

  /// The suggested roles for a number of players.
  final RoleSetup Function(int players) suggest;

  final Map<Role, String> titles;
  final Map<Role, String> powers;
  final Map<Role, String> emojis;

  /// Card pictures; a role without one shows its emoji.
  final Map<Role, String> art;
  final Map<Team, String> teams;

  /// The werewolf team in a count: '1 werewolf', '2 werewolves'.
  final String teamOne;
  final String teamMany;

  final Map<NightStep, String> stepNames;
  final Map<NightStep, String> stepLines;
  final String checkYes;
  final String checkNo;
  final String checkHint;
  final String talkLine;
  final String winVillage;
  final String winWolves;
  final String packIntro;
  final String packAlone;

  /// Ends the narrator's line on the night after the Cursed turned:
  /// `Tap Aina on the shoulder: they've <turnedTail>.`
  final String turnedTail;

  /// The night log's words after the turned player's name.
  final String turnedLog;

  final List<Color> nightSky;
  final List<Color> daySky;

  /// Headings and small accents (Werewolf's moon colour).
  final Color highlight;

  /// Big buttons and the werewolf team (Werewolf's blood red).
  final Color accent;

  /// True for a city skyline at night; false for Werewolf's moon and pines.
  final bool city;

  /// The card pictures' width over their height.
  final double artAspect;

  /// Team colours for text; a team not listed uses its card colour.
  final Map<Team, Color> teamText;

  /// The host's notebook background.
  final Color sheet;

  /// Whether setup starts with "Announce roles at the start" on.
  final bool announceByDefault;

  /// The rule book's "How to play": (heading, text) pairs.
  final List<(String, String)> howToPlay;

  /// The rule book's roles, grouped: (heading, team colour, roles).
  final List<(String, Team, List<Role>)> roleGroups;

  /// The rule book's few lines about each role.
  final Map<Role, String> roleRules;

  /// The line under the roles in the rule book.
  final String rolesNote;

  String get rulesTitle => '❔ $title rules';

  Color teamTextColor(Team t) => teamText[t] ?? teamColor(t);

  String get hostTitle => host[0].toUpperCase() + host.substring(1);

  String roleTitle(Role r) => titles[r] ?? r.title;
  String rolePower(Role r) => powers[r] ?? r.power;
  String roleEmoji(Role r) => emojis[r] ?? '❓';
  String? roleArt(Role r) => art[r];
  String teamName(Team t) => teams[t] ?? '';
  String teamCount(int n) => n == 1 ? '1 $teamOne' : '$n $teamMany';
  String stepName(NightStep s) => stepNames[s] ?? '';
  String stepLine(NightStep s) => stepLines[s] ?? '';
  String packLine(List<String> others) => others.isEmpty ? packAlone : '$packIntro${others.join(', ')}';

  static RoleSetup _werewolfSetup() => RoleSetup();

  static const WTheme werewolf = WTheme(
    title: 'Werewolf',
    headerEmoji: '🐺',
    host: 'narrator',
    namesKey: 'werewolf_names',
    saveKey: 'werewolf_game',
    toggles: [Role.seer, Role.doctor, Role.hunter, Role.tanner, Role.mayor, Role.cursed, Role.whiteWerewolf, Role.serialKiller],
    newSetup: _werewolfSetup,
    suggest: werewolfSuggestion,
    titles: {},
    powers: {},
    emojis: {
      Role.werewolf: '🐺',
      Role.seer: '🔮',
      Role.doctor: '🩺',
      Role.hunter: '🏹',
      Role.villager: '🧑‍🌾',
      Role.tanner: '😵',
      Role.godfather: '🎩',
      Role.silencer: '🤐',
      Role.vigilante: '🔫',
      Role.bodyguard: '🛡️',
      Role.mayor: '👑',
      Role.whiteWerewolf: '🤍',
      Role.serialKiller: '🔪',
      Role.cursed: '😈',
    },
    art: {
      Role.werewolf: 'assets/werewolf/werewolf.png',
      Role.seer: 'assets/werewolf/seer.png',
      Role.doctor: 'assets/werewolf/doctor.png',
      Role.hunter: 'assets/werewolf/hunter.png',
      Role.villager: 'assets/werewolf/villager.png',
      Role.tanner: 'assets/werewolf/tanner.png',
      Role.mayor: 'assets/werewolf/mayor.png',
      Role.whiteWerewolf: 'assets/werewolf/white_werewolf.png',
      Role.serialKiller: 'assets/werewolf/serial_killer.png',
      Role.cursed: 'assets/werewolf/cursed.png',
    },
    teams: {Team.village: 'Village team', Team.wolves: 'Werewolf team', Team.tanner: 'On your own', Team.solo: 'On your own'},
    teamOne: 'werewolf',
    teamMany: 'werewolves',
    stepNames: {
      NightStep.wolves: 'Werewolves',
      NightStep.whiteWolf: 'White Werewolf',
      NightStep.serialKiller: 'Serial Killer',
      NightStep.doctor: 'Doctor',
      NightStep.seer: 'Seer',
      NightStep.silencer: 'Silencer',
      NightStep.bodyguard: 'Bodyguard',
      NightStep.vigilante: 'Vigilante',
    },
    stepLines: {
      NightStep.wolves: 'Werewolves, open your eyes. Choose someone to kill.',
      NightStep.whiteWolf: 'White Werewolf, open your eyes. You may kill one of the other werewolves tonight, or no one.',
      NightStep.serialKiller: 'Serial Killer, open your eyes. Choose someone to kill.',
      NightStep.doctor: 'Doctor, open your eyes. Choose someone to save.',
      NightStep.seer: 'Seer, open your eyes. Choose someone to check.',
      NightStep.silencer: 'Silencer, open your eyes. Choose someone to silence tomorrow.',
      NightStep.bodyguard: 'Bodyguard, open your eyes. Choose someone to guard.',
      NightStep.vigilante: 'Vigilante, open your eyes. Do you want to shoot someone tonight?',
    },
    checkYes: '👍 Werewolf',
    checkNo: '👎 Not a werewolf',
    checkHint: 'Show the Seer with your thumb. Say nothing.',
    talkLine: 'Talk it over. Who do you think is a werewolf?',
    winVillage: 'The village wins!',
    winWolves: 'The werewolves win!',
    packIntro: 'Your pack: ',
    packAlone: 'You are the only werewolf.',
    turnedTail: 'joined you',
    turnedLog: 'was bitten and turned',
    nightSky: [Color(0xFF05061A), Color(0xFF0D1030), Color(0xFF1F2560)],
    daySky: [Color(0xFF7A3E1D), Color(0xFF5A2E16), Color(0xFF2E1A0E)],
    highlight: Color(0xFFFFF1C1),
    accent: Color(0xFFE53935),
    city: false,
    howToPlay: [
      ('The goal', 'A village is hiding werewolves. The village must find and vote them out before the werewolves take over. Some players play alone.'),
      ('The narrator', 'One friend holds the phone and does not play. The phone tells them what to say and what to tap.'),
      ('Night', 'Everyone closes their eyes. The narrator calls each role in turn; they wake, point at a player, and close their eyes again. Nobody else may look.'),
      ('Night order', 'Werewolves → White Werewolf (only on night 2, 4, 6…) → Serial Killer → Doctor → Seer. Only the roles in the game are called.'),
      ('All kills happen in the morning', "Not when a role points. So the Doctor's save works against every killer: if the Doctor saves the same player the White Werewolf picks, even a werewolf, that player lives."),
      ('Morning', 'Everyone wakes up. The narrator says who died in the night. If the "reveal roles" option is on, their role is shown.'),
      ('Day', 'Everyone talks: who is lying? Then everyone votes by pointing. The player with the most votes is out and may say last words. On a tie, the tied players face a re-vote; if it is still a tie, nobody is out.'),
      ('Dead players', 'They stay quiet for the rest of the game.'),
      ('Winning', 'The village wins when every werewolf (and the Serial Killer, if in the game) is gone. The werewolves win when they are as many as everyone else, once the White Werewolf and the Serial Killer (if in the game) are gone. Some roles win alone (see below).'),
    ],
    roleGroups: [
      ('Village team', Team.village, [Role.villager, Role.seer, Role.doctor, Role.hunter, Role.mayor, Role.cursed]),
      ('Werewolf team', Team.wolves, [Role.werewolf, Role.whiteWerewolf]),
      ('On their own', Team.tanner, [Role.tanner, Role.serialKiller]),
    ],
    roleRules: {
      Role.villager: 'No special power. Listen, ask questions and vote out the werewolves. Wins with the village.',
      Role.seer: 'Each night, point at one player. The narrator shows a thumbs up if they are a werewolf, thumbs down if not. Use it wisely: saying it out loud makes you a target.',
      Role.doctor: 'Each night, point at one player to save from being killed that night. You can save yourself, and the same player two nights in a row.',
      Role.hunter: 'If you die, by night or by vote, you shoot one player right away and they die too.',
      Role.mayor: 'Any day, you may say "I\'m the Mayor!"; the narrator confirms it. From then on your vote counts as two. Wins with the village.',
      Role.werewolf: 'Each night, the werewolves wake together and choose one player to kill. They know each other. By day, pretend to be a villager. The werewolves win when they are as many as everyone else, once the White Werewolf and the Serial Killer (if in the game) are gone.',
      Role.whiteWerewolf: "Wakes with the werewolves and kills with them. The other werewolves think you are one of them. Every second night (night 2, 4, 6…) you wake again alone and may kill one of the other werewolves. You win alone: when you are the last one alive, or one of the last two with a player who can't stop you.",
      Role.tanner: 'You hate your job and want to be voted out. If the village votes you out by day, you win alone and the game ends.',
      Role.cursed: "You start on the village team, with no power. If the werewolves pick you at night and nobody protects you, you don't die: you secretly join them. The narrator taps you on the shoulder on the next night's werewolf turn. From then on you wake, kill and win with the werewolves, and the Seer sees you as a werewolf.",
      Role.serialKiller: "Each night you wake alone and kill any player. The werewolves can't kill you; only the vote or the Hunter can. You win alone: when you are the last one alive, or one of the last two with a player who can't stop you.",
    },
    rolesNote: 'Not every role is in every game. The narrator chooses which roles to use.',
    teamText: {Team.wolves: Color(0xFFFFABA5), Team.village: Color(0xFFA5D6A7), Team.tanner: Color(0xFFD7CCC8), Team.solo: Color(0xFFD7CCC8)},
  );

  static RoleSetup _mafiaSetup() => RoleSetup();

  static const WTheme mafia = WTheme(
    title: 'Mafia',
    headerEmoji: '🕴️',
    host: 'host',
    namesKey: 'mafia_names',
    saveKey: 'mafia_game',
    toggles: [Role.seer, Role.doctor, Role.godfather, Role.silencer, Role.vigilante, Role.bodyguard, Role.cursed],
    newSetup: _mafiaSetup,
    suggest: mafiaSuggestion,
    titles: {
      Role.werewolf: 'Mafia',
      Role.godfather: 'Godfather',
      Role.silencer: 'Silencer',
      Role.seer: 'Detective',
      Role.doctor: 'Doctor',
      Role.vigilante: 'Vigilante',
      Role.bodyguard: 'Bodyguard',
      Role.villager: 'Civilian',
      Role.cursed: 'Recruit',
    },
    powers: {
      Role.werewolf: 'Each night, choose someone to eliminate with the rest of the Mafia. By day, act innocent.',
      Role.godfather: 'You lead the Mafia and eliminate with them. The Detective sees you as innocent.',
      Role.silencer: 'You eliminate with the Mafia. Each night, also choose someone who may not speak the next day.',
      Role.seer: 'Each night, choose one player and learn if they are in the Mafia.',
      Role.doctor: 'Each night, choose one player to protect from being killed. You can protect yourself.',
      Role.vigilante: 'Each night you may shoot one player. You only have one or two shots, so be sure!',
      Role.bodyguard: 'Each night, guard one player. If the Mafia attack them, you die instead.',
      Role.villager: 'No power. Talk, watch closely and vote out the Mafia.',
      Role.cursed: "You start in the town. If the Mafia targets you, you don't die: you join them.",
    },
    emojis: {
      Role.werewolf: '🕴️',
      Role.godfather: '🎩',
      Role.silencer: '🤐',
      Role.seer: '🔍',
      Role.doctor: '🩺',
      Role.vigilante: '🔫',
      Role.bodyguard: '🛡️',
      Role.villager: '🧑',
      Role.hunter: '🏹',
      Role.tanner: '😵',
      Role.cursed: '🤝',
    },
    art: {
      Role.werewolf: 'assets/mafia/werewolf.png',
      Role.godfather: 'assets/mafia/godfather.png',
      Role.silencer: 'assets/mafia/silencer.png',
      Role.seer: 'assets/mafia/seer.png',
      Role.doctor: 'assets/mafia/doctor.png',
      Role.vigilante: 'assets/mafia/vigilante.png',
      Role.bodyguard: 'assets/mafia/bodyguard.png',
      Role.villager: 'assets/mafia/villager.png',
      Role.cursed: 'assets/mafia/cursed.png',
    },
    artAspect: 0.5,
    teamText: {Team.wolves: Color(0xFFFFABA5), Team.village: Color(0xFFA5D6A7), Team.tanner: Color(0xFFD7CCC8), Team.solo: Color(0xFFD7CCC8)},
    sheet: Color(0xFF1A1014),
    announceByDefault: true,
    teams: {Team.village: 'Town team', Team.wolves: 'Mafia team', Team.tanner: 'On your own'},
    teamOne: 'Mafia member',
    teamMany: 'Mafia members',
    stepNames: {
      NightStep.wolves: 'Mafia',
      NightStep.silencer: 'Silencer',
      NightStep.bodyguard: 'Bodyguard',
      NightStep.doctor: 'Doctor',
      NightStep.seer: 'Detective',
      NightStep.vigilante: 'Vigilante',
    },
    stepLines: {
      NightStep.wolves: 'Mafia, open your eyes. Choose someone to eliminate.',
      NightStep.silencer: 'Silencer, open your eyes. Choose someone to silence tomorrow.',
      NightStep.bodyguard: 'Bodyguard, open your eyes. Choose someone to guard.',
      NightStep.doctor: 'Doctor, open your eyes. Choose someone to save.',
      NightStep.seer: 'Detective, open your eyes. Choose someone to investigate.',
      NightStep.vigilante: 'Vigilante, open your eyes. Do you want to shoot someone tonight?',
    },
    checkYes: '👍 Mafia',
    checkNo: '👎 Innocent',
    checkHint: 'Show the Detective with your thumb. Say nothing.',
    talkLine: 'Talk it over. Who do you think is in the Mafia?',
    winVillage: 'The town wins!',
    winWolves: 'The Mafia wins!',
    packIntro: 'Your Mafia family: ',
    packAlone: 'You are the only Mafia member.',
    turnedTail: 'joined the Mafia',
    turnedLog: 'was recruited by the Mafia',
    nightSky: [Color(0xFF0B0B0F), Color(0xFF1A1014), Color(0xFF3A0F14)],
    daySky: [Color(0xFF37474F), Color(0xFF263238), Color(0xFF15191C)],
    highlight: Color(0xFFFFD54F),
    accent: Color(0xFFC62828),
    city: true,
    howToPlay: [
      ('The goal', 'The Mafia is hiding in the town. The town must find and vote them out before the Mafia takes over.'),
      ('The host', 'One friend holds the phone and does not play. The phone tells them what to say and what to tap.'),
      ('Night', 'Everyone closes their eyes. The host calls each role in turn; they wake, point at a player, and close their eyes again.'),
      ('Night order', 'Mafia → Silencer → Bodyguard → Doctor → Detective → Vigilante. Only the roles in the game are called.'),
      ('All eliminations happen in the morning', "Not when a role points. So the Doctor's protection works against the Mafia and the Vigilante alike."),
      ('Morning', 'Everyone wakes up. The host says who was eliminated. If the "reveal roles" option is on, their role is shown.'),
      ('Day', 'Everyone talks, then votes by pointing. The player with the most votes is out and may say last words. On a tie, the tied players face a re-vote; if it is still a tie, nobody is out.'),
      ('Out players', 'They stay quiet for the rest of the game.'),
      ('Winning', 'The town wins when every Mafia member is gone. The Mafia wins when they are as many as everyone else.'),
    ],
    roleGroups: [
      ('Town team', Team.village, [Role.villager, Role.seer, Role.doctor, Role.vigilante, Role.bodyguard, Role.cursed]),
      ('Mafia team', Team.wolves, [Role.werewolf, Role.godfather, Role.silencer]),
    ],
    roleRules: {
      Role.villager: 'No special power. Talk, watch closely and vote out the Mafia.',
      Role.seer: 'Each night, point at one player. The host shows a thumbs up if they are in the Mafia, thumbs down if not. The Godfather fools you.',
      Role.doctor: 'Each night, point at one player to protect from being eliminated that night. You can protect yourself.',
      Role.vigilante: 'Each night you may shoot one player, or hold your fire. You have only one or two shots for the whole game, so be sure.',
      Role.bodyguard: 'Each night, guard one player. If the Mafia attacks them, you die instead, unless the Doctor protects you.',
      Role.werewolf: 'Each night, the Mafia wake together and choose one player to eliminate. They know each other. By day, act innocent.',
      Role.godfather: "The Mafia's boss. Eliminates with the Mafia, but the Detective sees you as innocent.",
      Role.silencer: 'Eliminates with the Mafia. Each night, also choose one player who may not speak the next day.',
      Role.cursed: "You start on the town team, with no power. If the Mafia pick you at night and nobody protects you, you aren't eliminated: you secretly join them. The host taps you on the shoulder on the next night's Mafia turn. From then on you wake, eliminate and win with the Mafia, and the Detective sees you as Mafia.",
    },
    rolesNote: 'Not every role is in every game. The host chooses which roles to use.',
  );
}

/// Gives the screens below it their theme; without one they are Werewolf.
class WThemeScope extends InheritedWidget {
  const WThemeScope({super.key, required this.theme, required super.child});

  final WTheme theme;

  /// The theme without listening for changes (safe in initState).
  static WTheme read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<WThemeScope>()?.theme ?? WTheme.werewolf;

  static WTheme of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WThemeScope>()?.theme ?? WTheme.werewolf;

  @override
  bool updateShouldNotify(WThemeScope old) => old.theme != theme;
}
