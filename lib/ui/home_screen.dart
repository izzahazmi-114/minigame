import 'package:flutter/material.dart';

import '../games/baling_selipar/baling_selipar_game.dart';
import '../games/color_flood/color_flood_game.dart';
import '../games/congkak/congkak_game.dart';
import '../games/congkak/congkak_logic.dart';
import '../games/crystal_drift/crystal_drift_game.dart';
import '../games/dam_haji/dam_haji_game.dart';
import '../games/dungeon_dash/dungeon_dash_game.dart';
import '../games/fishing_pond/fishing_pond_game.dart';
import '../games/fruit_merge/fruit.dart';
import '../games/fruit_merge/fruit_merge_game.dart';
import '../games/guli/guli_game.dart';
import '../games/laser_lab/laser_lab_game.dart';
import '../games/mini_golf/golf_scorecard.dart';
import '../games/mini_golf/mini_golf_game.dart';
import '../games/orbit_hop/orbit_hop_game.dart';
import '../games/pasar_malam/pasar_malam_game.dart';
import '../games/picture_logic/picture_logic_game.dart';
import '../games/pipe_flow/pipe_flow_game.dart';
import '../games/potion_sort/potion_sort_game.dart';
import '../games/rope_swing/rope_swing_game.dart';
import '../games/snake_garden/snake_garden_game.dart';
import '../games/stack_tower/stack_tower_game.dart';
import '../games/teh_tarik/teh_tarik_game.dart';
import '../games/tile_rush/tile_rush_game.dart';
import '../services/high_scores.dart';
import '../shared/mini_game.dart';
import 'game_screen.dart';

/// One entry on the home screen. [build] makes a fresh game screen each time.
class _Entry {
  const _Entry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.scoreKey,
    required this.howToPlay,
    required this.tips,
    required this.build,
    this.accent,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final Color? accent;

  /// Must match the game's [MiniGame.scoreKey] so the card can show the best.
  final String scoreKey;
  final String howToPlay;
  final List<String> tips;
  final Widget Function(_Entry entry) build;

  /// The game screen for [game], filled in from this entry.
  GameScreen screen(MiniGame game, {Widget? hud, Widget Function()? results}) => GameScreen(
    game: game,
    title: title,
    accent: accent ?? colors.first,
    icon: icon,
    howToPlay: howToPlay,
    tips: tips,
    extraHud: hud,
    results: results,
  );
}

final List<_Entry> _games = [
  _Entry(
    title: 'Orbit Hop',
    subtitle: 'Tap to jump between spinning planets. Time it right or drift into space.',
    icon: Icons.public,
    colors: const [Color(0xFF7C5CFF), Color(0xFFFF4FD8)],
    scoreKey: 'orbit_hop',
    howToPlay: 'Tap anywhere to jump',
    tips: const ['You circle each planet on your own.', 'Jump when you line up with the next planet.', 'Miss and you drift off into space.'],
    build: (e) => e.screen(OrbitHopGame()),
  ),
  _Entry(
    title: 'Fruit Merge Garden',
    subtitle: "Drop fruits in the crate. Two of a kind merge into a bigger one. Don't overflow!",
    icon: Icons.local_florist,
    colors: const [Color(0xFF3FA34D), Color(0xFFFFB347)],
    scoreKey: 'fruit_merge',
    howToPlay: 'Drag to aim, release to drop',
    tips: const ['Two of the same fruit merge into the next size up.', 'Bigger fruits are worth more.', 'Fruit piled over the top line for too long ends the game.'],
    build: (e) {
      final game = FruitMergeGame();
      return e.screen(game, hud: _NextFruit(next: game.nextTier));
    },
  ),
  _Entry(
    title: 'Tile Rush',
    subtitle: 'Tap café treats into the tray. Three of a kind clear. Fill all 7 slots and you lose.',
    icon: Icons.coffee,
    colors: const [Color(0xFF8D5B3A), Color(0xFFE8A87C)],
    scoreKey: 'tile_rush',
    howToPlay: 'Tap uncovered tiles. Match 3!',
    tips: const ['Only tiles with nothing on top can be picked.', 'Three of a kind in the tray clear away.', 'Fill all 7 tray slots and you lose.'],
    build: (e) {
      final game = TileRushGame();
      return e.screen(game, hud: StatusPill(game.status));
    },
  ),
  _Entry(
    title: 'Dungeon Dash',
    subtitle: 'Move one square at a time. Grab coins, dodge spikes and slimes, find the stairs.',
    icon: Icons.castle,
    colors: const [Color(0xFF3A3150), Color(0xFF6B5B8C)],
    accent: const Color(0xFF6B5B8C),
    scoreKey: 'dungeon_dash',
    howToPlay: 'Swipe, tap or use arrow keys to move',
    tips: const ['The dungeon only moves when you do.', 'Coins are 1 point; each staircase down is 10.', 'Watch out for spikes and slimes.'],
    build: (e) {
      final game = DungeonDashGame();
      return e.screen(game, hud: StatusPill(game.status));
    },
  ),
  _Entry(
    title: 'Stack Tower',
    subtitle: 'Tap to drop the sliding block. Overhangs get cut off. Perfect drops grow it back.',
    icon: Icons.view_agenda,
    colors: const [Color(0xFF2E86DE), Color(0xFF7EC8F2)],
    scoreKey: 'stack_tower',
    howToPlay: 'Tap to drop the block',
    tips: const ['Any part hanging over the edge is sliced off.', 'Perfect drops in a row grow the block back.', 'Miss the tower completely and it falls.'],
    build: (e) => e.screen(StackTowerGame()),
  ),
  _Entry(
    title: 'Pipe Flow',
    subtitle: 'Rotate pipes so water from the well reaches every flower before time runs out.',
    icon: Icons.water_drop,
    colors: const [Color(0xFF3FA9F5), Color(0xFF8BC48A)],
    scoreKey: 'pipe_flow',
    howToPlay: 'Tap a pipe to rotate it',
    tips: const ['Water flows out from the well.', 'Connect every flower before the timer runs out.'],
    build: (e) {
      final game = PipeFlowGame();
      return e.screen(game, hud: StatusPill(game.status));
    },
  ),
  _Entry(
    title: 'Crystal Drift',
    subtitle: 'Swipe to slide gems through space. Matching gems fuse. Merge beside rocks to break them.',
    icon: Icons.diamond,
    colors: const [Color(0xFF7C8CFF), Color(0xFF4CFFE1)],
    scoreKey: 'crystal_drift',
    howToPlay: 'Swipe or use arrow keys',
    tips: const ['Every gem slides as far as it can.', 'Two matching gems fuse into a bigger one.', 'Fuse gems next to a rock to break it.'],
    build: (e) => e.screen(CrystalDriftGame()),
  ),
  _Entry(
    title: 'Potion Sort',
    subtitle: 'Pour potions between bottles until every bottle holds a single color.',
    icon: Icons.science,
    colors: const [Color(0xFFB36BFF), Color(0xFFFF6BD6)],
    scoreKey: 'potion_sort',
    howToPlay: 'Tap a bottle, then tap where to pour',
    tips: const ['Pour onto the same color or into an empty bottle.', 'Each bottle holds 4 layers.', 'Every level can be solved.'],
    build: (e) {
      final game = PotionSortGame();
      return e.screen(game, hud: StatusPill(game.status));
    },
  ),
  _Entry(
    title: 'Laser Lab',
    subtitle: 'Flip mirrors to bounce the laser through every crystal before the timer ends.',
    icon: Icons.flare,
    colors: const [Color(0xFFFF3B5C), Color(0xFF1C2E36)],
    scoreKey: 'laser_lab',
    howToPlay: 'Tap a mirror to flip it',
    tips: const ['Each tap flips a mirror to its other angle.', 'Light up every crystal before time runs out.'],
    build: (e) {
      final game = LaserLabGame();
      return e.screen(game, hud: StatusPill(game.status));
    },
  ),
  _Entry(
    title: 'Rope Swing',
    subtitle: 'Hold to grab a branch, let go to fly. Swing as far as you can and grab bananas.',
    icon: Icons.forest,
    colors: const [Color(0xFF2F7D4F), Color(0xFFFFE14C)],
    scoreKey: 'rope_swing',
    howToPlay: 'Hold to grab, release to fly',
    tips: const ['Holding grabs the nearest branch ahead.', 'Keep holding to build up your swing.', 'Bananas are worth bonus points. Stay out of the river!'],
    build: (e) => e.screen(RopeSwingGame()),
  ),
  _Entry(
    title: 'Snake Garden',
    subtitle: 'Steer a growing caterpillar to eat leaves without biting itself. Finish a level to become a butterfly.',
    icon: Icons.eco,
    colors: const [Color(0xFF3F8F2F), Color(0xFF9BE15D)],
    scoreKey: 'snake_garden',
    howToPlay: 'Swipe, tap or use arrow keys to steer',
    tips: const ['Each leaf makes the caterpillar longer.', 'The edges wrap around to the other side.', "Don't bite yourself!", 'Eat enough leaves to turn into a butterfly.'],
    build: (e) {
      final game = SnakeGardenGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([('Level', '${game.garden.level}'), ('Leaves', '${game.totalLeaves}')]),
      );
    },
  ),
  _Entry(
    title: 'Mini Golf Doodle',
    subtitle: 'Drag back to aim and set the power, then let go. Bank off walls and bouncers to sink the putt.',
    icon: Icons.golf_course,
    colors: const [Color(0xFF5B6B7A), Color(0xFFB8C7D6)],
    accent: const Color(0xFF3A3A44),
    scoreKey: 'mini_golf',
    howToPlay: 'Drag back, release to putt',
    tips: const ['Pull back farther for a harder shot.', 'Bank off walls; bouncers kick the ball away.', 'Fewer strokes, more points. 8 strokes max per hole.'],
    build: (e) {
      final game = MiniGolfGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => GolfScorecard(List.of(game.card)));
    },
  ),
  _Entry(
    title: 'Picture Logic',
    subtitle: 'Use the number clues on each row and column to fill in a hidden picture.',
    icon: Icons.apps,
    colors: const [Color(0xFF3A3A50), Color(0xFF8E8AA6)],
    accent: const Color(0xFF5B5794),
    scoreKey: 'picture_logic',
    howToPlay: 'Tap or drag to fill squares',
    tips: const [
      'Each number is a run of filled squares, in order, with gaps between runs.',
      'Switch to Mark to cross out squares you know are empty.',
      'Filling a wrong square costs one of your 3 hearts.',
      'Finish a picture with no mistakes for a bonus.',
    ],
    build: (e) {
      final game = PictureLogicGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Pictures', '${game.solvedCount}')]));
    },
  ),
  _Entry(
    title: 'Fishing Pond',
    subtitle: 'Cast your line, wait for a bite, then reel in carefully. Fish as much as you can before sunset.',
    icon: Icons.phishing,
    colors: const [Color(0xFF2F7A9E), Color(0xFF6FB35C)],
    scoreKey: 'fishing_pond',
    howToPlay: 'Hold to cast · press on a bite · hold to reel',
    tips: const [
      'Release the cast when the power is where you want it. Far casts find rarer fish.',
      'Little nibbles shake the float. Wait for the big dip, then press!',
      'While reeling, keep the line tension in the green.',
      'Too tight and the line snaps; too slack and the fish escapes.',
    ],
    build: (e) {
      final game = FishingPondGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Fish', '${game.catches.length}'),
          ('Biggest', game.bestCatch == null ? '–' : '${game.catches.map((c) => c.kilos).reduce((a, b) => a > b ? a : b)} kg'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Color Flood',
    subtitle: 'Pick colours to spread from the corner. Flood the whole board before you run out of moves.',
    icon: Icons.format_color_fill,
    colors: const [Color(0xFF4FA3FF), Color(0xFFFF8AD8)],
    scoreKey: 'color_flood',
    howToPlay: 'Tap a colour (or any tile) to flood',
    tips: const [
      'You own the top-left corner, outlined in white.',
      'Picking a colour soaks up every touching tile of that colour.',
      'Fill the board within the move limit. Spare moves are bonus points.',
      'Boards get bigger and more colourful every level.',
    ],
    build: (e) {
      final game = ColorFloodGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Level', '${game.flood.level}')]));
    },
  ),
];

/// Traditional and themed games from Malaysia, shown in their own section.
final List<_Entry> _malaysianGames = [
  _Entry(
    title: 'Congkak',
    subtitle: 'The classic seed-sowing board game. Sow round the board and fill your rumah before the computer does.',
    icon: Icons.grain,
    colors: const [Color(0xFF8A4F24), Color(0xFFD9A066)],
    scoreKey: 'congkak',
    howToPlay: 'Tap one of your holes to sow',
    tips: const [
      'Seeds are dropped one by one round the board.',
      'Last seed in your rumah (store)? Go again!',
      'Land in a full hole and you keep sowing from there.',
      'Land in an empty hole on your side to capture the seeds opposite.',
    ],
    build: (e) {
      final game = CongkakGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Your seeds', '${game.board.store(Side.player)}'),
          ('Computer', '${game.board.store(Side.computer)}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Guli',
    subtitle: 'Flick your marble to knock the others out of the ring drawn in the sand.',
    icon: Icons.bubble_chart,
    colors: const [Color(0xFFC9A26B), Color(0xFF3FA9F5)],
    accent: const Color(0xFF2E86DE),
    scoreKey: 'guli',
    howToPlay: 'Drag back, release to flick',
    tips: const [
      'Knock marbles out of the ring for points.',
      'Several in one shot earns a combo bonus.',
      'A shot that knocks nothing out costs a life.',
      'Clear the ring to start the next round and win back a life.',
    ],
    build: (e) {
      final game = GuliGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([('Round', '${game.guli.round}'), ('Marbles', '${game.guli.totalKnocked}')]),
      );
    },
  ),
  _Entry(
    title: 'Baling Selipar',
    subtitle: 'Knock down the tin-can tower with your slipper, then rebuild it before you get tagged!',
    icon: Icons.sports_handball,
    colors: const [Color(0xFF1E88E5), Color(0xFF6DB34D)],
    scoreKey: 'baling_selipar',
    howToPlay: 'Drag back to throw, tap cans to rebuild',
    tips: const [
      'You get 3 slippers to knock the cans over.',
      'Cans with nothing under them fall too.',
      'Then tap the fallen cans fast to stack them back up.',
      "Rebuild before the chaser reaches you or you're tagged!",
    ],
    build: (e) {
      final game = BalingSeliparGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Round', '${game.selipar.round}')]));
    },
  ),
  _Entry(
    title: 'Dam Haji',
    subtitle: 'Malaysian checkers. Jump to capture, reach the far side and your piece becomes a flying haji.',
    icon: Icons.grid_on,
    colors: const [Color(0xFF7A1F33), Color(0xFFC9A227)],
    scoreKey: 'dam_haji',
    howToPlay: 'Tap a piece, then tap where to move',
    tips: const [
      'Pieces move forward diagonally but capture in any direction.',
      'If you can capture, you must, and keep jumping while you can.',
      'Reach the far row to crown a haji: it flies any distance.',
      'Win by leaving the computer with no moves.',
    ],
    build: (e) {
      final game = DamHajiGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Taken', '${12 - game.dam.count(player: false)}'),
          ('Lost', '${12 - game.dam.count(player: true)}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Teh Tarik Master',
    subtitle: 'Pull the tea high for a frothy top without spilling. Serve every customer just how they like it.',
    icon: Icons.local_cafe,
    colors: const [Color(0xFFB5763C), Color(0xFFF6E7C8)],
    accent: const Color(0xFF9A5B26),
    scoreKey: 'teh_tarik',
    howToPlay: 'Hold to pour and pull, release to serve',
    tips: const [
      'Holding pours and lifts the mug higher.',
      'Higher pulls make more foam, but the stream starts to sway.',
      'Let go once the glass is past the FULL line to serve.',
      'Overflowing or slow service is a strike. Three and the stall closes.',
    ],
    build: (e) {
      final game = TehTarikGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Served', '${game.tarik.served}')]));
    },
  ),
  _Entry(
    title: 'Pasar Malam Rush',
    subtitle: 'Serve satay, cendol and nasi lemak at a busy night market before customers give up.',
    icon: Icons.storefront,
    colors: const [Color(0xFF2B2160), Color(0xFFD32F2F)],
    accent: const Color(0xFFD32F2F),
    scoreKey: 'pasar_malam',
    howToPlay: 'Tap a customer, then their ingredients in order',
    tips: const [
      'Follow the recipe in the order bubble, left to right.',
      'A wrong ingredient makes that customer less patient.',
      'Cendol and nasi lemak unlock as you serve more people.',
      'Three customers walk off and the stall closes.',
    ],
    build: (e) {
      final game = PasarMalamGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Served', '${game.pasar.served}')]));
    },
  ),
];

/// Every game, for counting best scores.
List<_Entry> get _allGames => [..._games, ..._malaysianGames];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final Map<String, int> _bests = {};
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void initState() {
    super.initState();
    _loadBests();
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Future<void> _loadBests() async {
    for (final e in _allGames) {
      final b = await HighScores.best(e.scoreKey);
      if (!mounted) return;
      setState(() => _bests[e.scoreKey] = b);
    }
  }

  Future<void> _open(_Entry entry) async {
    // Build once: a route's builder can run again on rebuilds, which would
    // otherwise start a fresh game mid-play.
    final screen = entry.build(entry);
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        reverseTransitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, _, _) => screen,
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween(begin: 1.06, end: 1.0).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      ),
    );
    _loadBests();
  }

  /// Fades and slides card [i] in shortly after the one before it.
  Widget _staggered(int i, Widget child) {
    final start = (i * 0.05).clamp(0.0, 0.6);
    final anim = CurvedAnimation(parent: _intro, curve: Interval(start, (start + 0.4).clamp(0.0, 1.0), curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(anim), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final played = _bests.values.where((b) => b > 0).length;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1B1C3A), Color(0xFF14152B), Color(0xFF0E0F20)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  const SizedBox(height: 20),
                  _staggered(0, _header(played)),
                  const SizedBox(height: 28),
                  for (var i = 0; i < _games.length; i++) ...[
                    _staggered(i + 1, _card(_games[i])),
                    const SizedBox(height: 14),
                  ],
                  const SizedBox(height: 14),
                  _staggered(_games.length + 1, const _SectionHeader(title: 'Permainan Malaysia', subtitle: 'Traditional games and kampung favourites')),
                  const SizedBox(height: 16),
                  for (var i = 0; i < _malaysianGames.length; i++) ...[
                    _staggered(_games.length + 2 + i, _card(_malaysianGames[i])),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(_Entry e) => _GameCard(entry: e, best: _bests[e.scoreKey] ?? 0, onTap: () => _open(e));

  Widget _header(int played) {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (r) => const LinearGradient(colors: [Color(0xFFFFFFFF), Color(0xFFC9B8FF)]).createShader(r),
          child: const Text(
            'Mini Games',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -0.5),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${_allGames.length} games · pick one',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
        if (played > 0) ...[
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFC94A), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Best scores in $played of ${_allGames.length} games',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _GameCard extends StatefulWidget {
  const _GameCard({required this.entry, required this.best, required this.onTap});

  final _Entry entry;
  final int best;
  final VoidCallback onTap;

  @override
  State<_GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<_GameCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    return AnimatedScale(
      scale: _down ? 0.97 : 1,
      duration: const Duration(milliseconds: 120),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: e.colors.first.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 6))],
        ),
        child: Material(
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (v) => setState(() => _down = v),
            child: Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: e.colors),
              ),
              child: Stack(
                children: [
                  // A big faded copy of the icon as a backdrop.
                  Positioned(
                    right: -18,
                    bottom: -22,
                    child: Icon(e.icon, size: 120, color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                          ),
                          child: Icon(e.icon, size: 34, color: Colors.white),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.title,
                                style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                e.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 13.5, height: 1.3),
                              ),
                              if (widget.best > 0) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.emoji_events_rounded, size: 14, color: Color(0xFFFFE08A)),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Best ${widget.best}',
                                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 38),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A heading that starts a group of games on the home screen.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Red, white, blue and yellow stripes as a nod to the Jalur Gemilang.
        Column(
          children: [
            for (final c in const [Color(0xFFCC0001), Color(0xFFFFFFFF), Color(0xFF010066), Color(0xFFFFCC00)])
              Container(width: 6, height: 11, color: c),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
              Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
        ),
      ],
    );
  }
}

/// A row of labelled numbers for the game-over panel.
class _ResultStats extends StatelessWidget {
  const _ResultStats(this.stats);

  final List<(String, String)> stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (label, value) in stats)
          Expanded(
            child: Column(
              children: [
                Text(label.toUpperCase(), style: TextStyle(fontSize: 11, letterSpacing: 1, color: Colors.grey.shade600, fontWeight: FontWeight.w800)),
                Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Small "next fruit" bubble shown under the score bar.
class _NextFruit extends StatelessWidget {
  const _NextFruit({required this.next});

  final ValueNotifier<int> next;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Next', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          ValueListenableBuilder<int>(
            valueListenable: next,
            builder: (_, tier, _) => CustomPaint(size: const Size(32, 32), painter: _FruitPainter(tier)),
          ),
        ],
      ),
    );
  }
}

class _FruitPainter extends CustomPainter {
  _FruitPainter(this.tier);

  final int tier;

  @override
  void paint(Canvas canvas, Size size) {
    // Fruits are drawn in meters; scale so the biggest starting fruit fills the bubble.
    final scale = size.width / 2 / (fruitTypes[4].radius * 1.15);
    canvas.translate(size.width / 2, size.height / 2 + 1);
    canvas.scale(scale);
    paintFruit(canvas, tier);
  }

  @override
  bool shouldRepaint(_FruitPainter old) => old.tier != tier;
}
