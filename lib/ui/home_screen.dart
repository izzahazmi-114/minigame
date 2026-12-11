import 'package:flutter/material.dart';

import '../games/baling_selipar/baling_selipar_game.dart';
import '../games/batik_painter/batik_painter_game.dart';
import '../games/big_two/big_two_game.dart';
import '../games/block_puzzle/block_puzzle_game.dart';
import '../games/gasing/gasing_game.dart';
import '../games/kampung_defence/kampung_defence_game.dart';
import '../games/kampung_defence/td_logic.dart';
import '../games/sea_battle/sea_battle_game.dart';
import '../games/monsoon_run/monsoon_run_game.dart';
import '../games/make24/make24_game.dart';
import '../games/code_breaker/code_breaker_game.dart';
import '../games/echo_lights/echo_lights_game.dart';
import '../games/colour_trap/colour_trap_game.dart';
import '../games/math_sprint/math_sprint_game.dart';
import '../games/n_back/n_back_game.dart';
import '../games/water_jugs/water_jugs_game.dart';
import '../games/shape_turn/shape_turn_game.dart';
import '../games/quick_count/quick_count_game.dart';
import '../games/kira_duit/kira_duit_game.dart';
import '../games/spell_it/spell_it_game.dart';
import '../games/lava_leap/lava_leap_game.dart';
import '../games/anagram/anagram_game.dart';
import '../games/typing_race/typing_race_game.dart';
import '../games/air_hockey/air_hockey_game.dart';
import '../games/archery/archery_game.dart';
import '../games/word_chain/word_chain_game.dart';
import '../games/word_guess/word_guess_game.dart';
import '../games/word_rain/word_rain_game.dart';
import '../games/zombie_typer/zombie_typer_game.dart';
import '../games/lanterns/lanterns_game.dart';
import '../games/kucing_snack/kucing_snack_game.dart';
import '../games/hanoi/hanoi_game.dart';
import '../games/carrom/carrom_game.dart';
import '../games/chess/chess_game.dart';
import '../games/color_flood/color_flood_game.dart';
import '../games/congkak/congkak_game.dart';
import '../games/congkak/congkak_logic.dart';
import '../games/crystal_drift/crystal_drift_game.dart';
import '../games/cup_shuffle/cup_shuffle_game.dart';
import '../games/dam_haji/dam_haji_game.dart';
import '../games/dots_boxes/dots_boxes_game.dart';
import '../games/draw_bridge/draw_bridge_game.dart';
import '../games/draw_it_out/draw_it_out_game.dart';
import '../games/matchstick/match_logic.dart';
import '../games/matchstick/matchstick_game.dart';
import '../games/lompat_getah/getah_logic.dart';
import '../games/lompat_getah/lompat_getah_game.dart';
import '../games/maze_runner/maze_runner_game.dart';
import '../games/dungeon_dash/dungeon_dash_game.dart';
import '../games/fishing_pond/fishing_pond_game.dart';
import '../games/fold_punch/fold_punch_game.dart';
import '../games/four_in_a_row/four_in_a_row_game.dart';
import '../games/fruit_merge/fruit.dart';
import '../games/fruit_merge/fruit_merge_game.dart';
import '../games/guli/guli_game.dart';
import '../games/hartanah/hartanah_game.dart';
import '../games/highway_dash/highway_dash_game.dart';
import '../games/hot_potato/hot_potato_game.dart';
import '../games/laser_lab/laser_lab_game.dart';
import '../games/letter_grid/letter_grid_game.dart';
import '../games/lights_out/lights_out_game.dart';
import '../games/kutip_kelapa/kutip_kelapa_game.dart';
import '../games/last_card/last_card_game.dart';
import '../games/last_card/last_card_logic.dart';
import '../games/loop_line/loop_line_game.dart';
import '../games/ludo/ludo_game.dart';
import '../games/mini_golf/golf_scorecard.dart';
import '../games/mini_golf/mini_golf_game.dart';
import '../games/orbit_hop/orbit_hop_game.dart';
import '../games/paper_plane/paper_plane_game.dart';
import '../games/pasar_malam/pasar_malam_game.dart';
import '../games/picture_logic/picture_logic_game.dart';
import '../games/pipe_flow/pipe_flow_game.dart';
import '../games/jalan_sesak/jalan_sesak_game.dart';
import '../games/pattern_recall/pattern_recall_game.dart';
import '../games/tolak_kotak/tolak_kotak_game.dart';
import '../games/robot_pantul/robot_pantul_game.dart';
import '../games/permaisuri/permaisuri_game.dart';
import '../games/potion_sort/potion_sort_game.dart';
import '../games/reaction_duel/reaction_duel_game.dart';
import '../games/reversi/reversi_game.dart';
import '../games/rope_swing/rope_swing_game.dart';
import '../games/snake_garden/snake_garden_game.dart';
import '../games/snakes_ladders/snakes_ladders_game.dart';
import '../games/star_patrol/star_patrol_game.dart';
import '../games/spiral_drop/spiral_drop_game.dart';
import '../games/stack_tower/stack_tower_game.dart';
import '../games/sudoku/sudoku_game.dart';
import '../games/tangram/tangram_game.dart';
import '../games/tangram/tangram_logic.dart';
import '../games/teh_tarik/teh_tarik_game.dart';
import '../games/tile_rush/tile_rush_game.dart';
import '../games/turf_grab/turf_grab_game.dart';
import '../games/ultimate_ttt/ultimate_ttt_game.dart';
import '../games/clue_cards/clue_cards_screen.dart';
import '../games/imposter_word/imposter_screen.dart';
import '../games/werewolf/werewolf_screen.dart';
import '../games/werewolf/werewolf_theme.dart';
import '../games/wau_glide/wau_glide_game.dart';
import '../games/word_search/word_search_game.dart';
import '../services/game_shelf.dart';
import '../services/high_scores.dart';
import '../cooking/ui/recipe_book.dart';
import '../stories/ui/case_file.dart';
import '../stories/ui/stories_home.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/sound.dart';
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
    title: 'Jalan Sesak',
    subtitle: 'The car park is jammed! Slide cars and lorries aside to drive your red car out.',
    icon: Icons.directions_car,
    colors: const [Color(0xFFE5404F), Color(0xFF2E3440)],
    scoreKey: 'jalan_sesak',
    howToPlay: 'Drag a car or lorry along its lane',
    tips: const ['Cars only slide forward or back.', 'Solve in the fewest moves for 3 stars.', 'A hint costs your stars for that level.'],
    build: (e) {
      final game = JalanSesakGame();
      return e.screen(game, hud: StatusPill(game.status));
    },
  ),
  _Entry(
    title: 'Tolak Kotak',
    subtitle: 'Push every crate onto a marked spot. You can push but never pull, so think ahead!',
    icon: Icons.inventory_2,
    colors: const [Color(0xFFC68B59), Color(0xFF3E2C23)],
    scoreKey: 'tolak_kotak',
    howToPlay: 'Swipe to walk, or tap where to go',
    tips: const ['Walk into a crate to push it.', 'A crate in a corner is stuck for good: undo!', 'Fewest pushes earns 3 stars.'],
    build: (e) {
      final game = TolakKotakGame();
      return e.screen(game, hud: StatusPill(game.status));
    },
  ),
  _Entry(
    title: 'Robot Pantul',
    subtitle: 'Robots slide until they hit something. Get the star robot onto the star. Use the others as stoppers!',
    icon: Icons.smart_toy,
    colors: const [Color(0xFFE57373), Color(0xFF2E3440)],
    scoreKey: 'robot_pantul',
    howToPlay: 'Swipe a robot to send it sliding',
    tips: const ['Robots only stop at walls or other robots.', 'Park a helper robot to make a stopper.', 'Fewest moves earns 3 stars.'],
    build: (e) {
      final game = RobotPantulGame();
      return e.screen(game, hud: StatusPill(game.status));
    },
  ),
  _Entry(
    title: 'Permaisuri',
    subtitle: 'One queen in every row, column and colour. No two may touch. Pure logic, no guessing!',
    icon: Icons.workspace_premium,
    colors: const [Color(0xFFFFB300), Color(0xFF1F1B2E)],
    scoreKey: 'permaisuri',
    howToPlay: 'Tap a square for ✕, tap again for a queen',
    tips: const ["Mark ✕ where a queen can't go.", 'A colour stuck in one row owns that row.', 'No hints earns 3 stars.'],
    build: (e) {
      final game = PermaisuriGame();
      return e.screen(game, hud: StatusPill(game.status));
    },
  ),
  _Entry(
    title: 'Pattern Recall',
    subtitle: 'Squares flash for a moment. Count them, or tap them back. How much can you remember?',
    icon: Icons.grid_view_rounded,
    colors: const [Color(0xFF26C6DA), Color(0xFF283593)],
    scoreKey: 'pattern_recall_pattern',
    howToPlay: 'Watch the flash, then answer',
    tips: const ['Count: type how many boxes flashed.', 'Pattern: tap the lit squares, any order.', 'The flash gets shorter each round.'],
    build: (e) {
      final game = PatternRecallGame();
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
    tips: const ['Pull back farther for a harder shot.', 'Bank off walls; bouncers kick the ball away.', 'Fewer strokes, more points. 8 strokes max per hole.', 'Sand slows the ball; water costs a stroke and puts you back.', 'Time your putt past the spinning windmill bars.'],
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
  _Entry(
    title: 'Highway Dash',
    subtitle: 'Weave through evening traffic on a four-lane highway. The faster you go, the tighter it gets.',
    icon: Icons.directions_car,
    colors: const [Color(0xFFE53935), Color(0xFF3A3B47)],
    scoreKey: 'highway_dash',
    howToPlay: 'Tap left or right of your car, or swipe, to change lanes',
    tips: const [
      'Every lane change is one step. Plan ahead as traffic gets denser.',
      'Each row of cars always leaves a lane open.',
      'Coins are worth 5. Distance scores 1 per metre.',
      'Arrow keys or A/D work too.',
    ],
    build: (e) {
      final game = HighwayDashGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Metres', '${game.road.meters}'),
          ('Coins', '${game.road.coinsTaken}'),
          ('Passed', '${game.road.overtakes}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Turf Grab',
    subtitle: 'Leave your ground, draw a loop and come home to claim everything inside it.',
    icon: Icons.format_paint,
    colors: const [Color(0xFF2F80ED), Color(0xFFFF8A3D)],
    scoreKey: 'turf_grab',
    howToPlay: 'Swipe to steer',
    tips: const [
      'Outside your ground you leave a trail. Get home to claim it.',
      'Run over a rival’s trail to knock them out (+50).',
      'If anyone touches your trail, or you hit the edge, you’re out.',
      'Score is 10 points per percent of the field you hold at your biggest.',
    ],
    build: (e) {
      final game = TurfGrabGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Biggest', '${game.bestPercent.toStringAsFixed(1)}%'),
          ('Knockouts', '${game.knockouts}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Spiral Drop',
    subtitle: 'Spin the spiral tower so the bouncing ball drops through the gaps. Avoid the red!',
    icon: Icons.sports_baseball,
    colors: const [Color(0xFFFF6FB5), Color(0xFF3A2A7A)],
    scoreKey: 'spiral_drop',
    howToPlay: 'Drag left and right to spin the tower',
    tips: const [
      'Line up a gap under the ball to fall to the next ring.',
      'Landing on red ends the run.',
      'Fall through 3 rings without bouncing and the ball catches fire: it smashes through anything, even red.',
      'Each ring scores more the longer your streak.',
    ],
    build: (e) {
      final game = SpiralDropGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Rings', '${game.spiral.ringsPassed}')]));
    },
  ),
  _Entry(
    title: 'Star Patrol',
    subtitle: 'Your ship fires on its own. Dodge, aim and blast waves of invaders, with a boss every fifth wave.',
    icon: Icons.rocket_launch,
    colors: const [Color(0xFF29B6F6), Color(0xFF070B1E)],
    scoreKey: 'star_patrol',
    howToPlay: 'Drag left and right to steer',
    tips: const [
      'Red saucers fly straight, green bugs weave, purple gunners stop and shoot at you.',
      'Grab power-ups: 3 for triple shot, S for a shield that takes one hit.',
      'You have 3 lives, with a moment of safety after each hit.',
      'Arrow keys or A/D work too.',
    ],
    build: (e) {
      final game = StarPatrolGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Wave', '${game.battle.wave}'),
          ('Kills', '${game.battle.kills}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Wau Glide',
    subtitle: 'Tap to lift your wau bulan kite through the bamboo. Grab ketupat for bonus points.',
    icon: Icons.paragliding,
    colors: const [Color(0xFFE53935), Color(0xFF7EC8F2)],
    scoreKey: 'wau_glide',
    howToPlay: 'Tap to lift the kite',
    tips: const [
      'Each tap gives a lift; gravity does the rest.',
      'Gaps get narrower and the wind faster as you go.',
      'Every gap is 1 point. A ketupat is worth 3.',
      'Space or the up arrow works too.',
    ],
    build: (e) {
      final game = WauGlideGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Gaps', '${game.glide.passed}'),
          ('Ketupat', '${game.glide.treats}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Paper Plane',
    subtitle: 'Throw a paper plane from the classroom window and ride the wind across the school field.',
    icon: Icons.send,
    colors: const [Color(0xFF6EC6F5), Color(0xFF7CC26B)],
    accent: const Color(0xFF1E88E5),
    scoreKey: 'paper_plane',
    howToPlay: 'Drag back to aim, let go to throw. Hold to lift the nose.',
    tips: const [
      'Pull back farther for a harder throw. Aim a little upward.',
      'Check the windsock: a tailwind carries you farther, a headwind holds you back.',
      'Fly through warm air over the court and canteen to climb.',
      'Hold to raise the nose when gliding low, but too long and it stalls.',
      'Three throws per game. Every metre and every star counts.',
    ],
    build: (e) {
      final game = PaperPlaneGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Best', '${game.bestThrow} m'),
          ('Total', '${game.distances.fold(0, (a, b) => a + b)} m'),
          ('Stars', '${game.totalStars}'),
        ]),
      );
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
      'Capturing is your choice. Once you start, keep jumping while you can.',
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
  _Entry(
    title: 'Carrom',
    subtitle: 'Flick the striker to pocket your white coins before the computer sinks its black ones.',
    icon: Icons.adjust,
    colors: const [Color(0xFF8D6E63), Color(0xFFF3D9A4)],
    accent: const Color(0xFF6D4C41),
    scoreKey: 'carrom',
    howToPlay: 'Slide the striker along your line, then drag back from it to shoot',
    tips: const [
      'Pocket a white coin and you shoot again.',
      'Pocketing the striker is a foul: one of your coins comes back.',
      'Pocket the red queen, then cover it with a white coin in the next shot.',
      'First to clear all their coins wins.',
    ],
    build: (e) {
      final game = CarromGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Yours', '${game.match.playerCoins}/9'), ('Computer', '${game.match.computerCoins}/9')]));
    },
  ),
  _Entry(
    title: 'Gasing Battle',
    subtitle: 'Launch your spinning top into the bowl and knock rivals out. Beat 8 kampung champions.',
    icon: Icons.toys,
    colors: const [Color(0xFF8D5A2B), Color(0xFFFFE082)],
    scoreKey: 'gasing',
    howToPlay: 'Pull back and let go to launch. Swipe or tap to dash.',
    tips: const [
      'Serang hits hard, Bertahan is heavy, Tahan Lama spins the longest.',
      'Pull back further for a faster launch and more spin.',
      'Dash into your rival to knock them toward the rim. Each dash costs a little spin.',
      'A top that leaves the bowl or stops spinning loses. Best of 3 rounds.',
    ],
    build: (e) {
      final game = GasingGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Rivals beaten', '${game.beaten}'), ('Rounds won', '${game.roundsWon}')]));
    },
  ),
  _Entry(
    title: 'Kampung Defence',
    subtitle: 'Build lastik, sumpit and bamboo cannons to stop monkeys, boars, crows and tigers.',
    icon: Icons.shield,
    colors: const [Color(0xFF2F5A2A), Color(0xFFC9A26B)],
    scoreKey: 'kampung_defence',
    howToPlay: 'Tap grass to build, then start the wave',
    tips: const [
      'Lastik shoots fast. Sumpit slows animals down. Meriam Buluh blasts groups, but can’t hit crows.',
      'Build at corners: towers there cover more of the path.',
      'Tap a tower to upgrade it or sell it.',
      'Survive all 15 waves. Tigers come in waves 10 and 15!',
    ],
    build: (e) {
      final game = KampungDefenceGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Wave', '${game.td.wave}/${TdGame.totalWaves}'), ('Kills', '${game.td.kills}')]));
    },
  ),
  _Entry(
    title: 'Batik Painter',
    subtitle: 'Drop the dye and stop it right at the wax line. Too long and it bleeds!',
    icon: Icons.brush,
    colors: const [Color(0xFF8E3B46), Color(0xFF2B1B3D)],
    scoreKey: 'batik_painter',
    howToPlay: "Hold on a section to spread the dye. Let go when it's full.",
    tips: const [
      'Let go between 85% and full. Close to full scores a Perfect.',
      'Hold too long and the dye bleeds over the wax. You lose a life.',
      'Finish the cloth before the timer runs out.',
      'Later cloths have more sections and faster dye.',
    ],
    build: (e) {
      final game = BatikPainterGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Cloths', '${game.batik.clothsDone}'), ('Perfect', '${game.batik.perfects}')]));
    },
  ),
  _Entry(
    title: 'Lompat Getah',
    subtitle: 'Jump the rubber band as it goes up from ankle to hands up. Play solo or take turns with a friend.',
    icon: Icons.sports_gymnastics,
    colors: const [Color(0xFFE0A030), Color(0xFF3B2A1A)],
    scoreKey: 'lompat_getah',
    howToPlay: 'Hold to charge, let go at the mark to jump',
    tips: const [
      'Your power swings up and down. Let go when it is above the line.',
      'Jump from the mark on the ground. Too early or too late and you hit the band.',
      'You get 2 tries at each height.',
      '2 Players: take turns. Miss both tries and you are out.',
    ],
    build: (e) {
      final game = LompatGetahGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats(
          game.getah.mode == GetahMode.solo
              ? [('Cleared', '${game.getah.levelsCleared}'), ('First try', '${game.getah.firstTryClears}')]
              : [('Winner', game.getah.winner == null ? '-' : game.nameOf(game.getah.winner!)), ('Height', levelName(game.getah.level))],
        ),
      );
    },
  ),
  _Entry(
    title: 'Monsoon Run',
    subtitle: 'The flood is rising! Jump across the rooftops and stay out of the water.',
    icon: Icons.water,
    colors: const [Color(0xFF3A6EA5), Color(0xFF1B2A3A)],
    scoreKey: 'monsoon_run',
    howToPlay: 'Tap to jump. Hold for a higher jump.',
    tips: const [
      'Low roofs go under as the water rises. Aim for the high ones.',
      'Grab kuih for bonus points.',
      'An umbrella floats you out of the water once.',
      'The run gets faster the further you go.',
    ],
    build: (e) {
      final game = MonsoonRunGame();
      return e.screen(game, results: () => _ResultStats([('Distance', '${game.run.meters} m'), ('Kuih', '${game.run.kuihEaten}')]));
    },
  ),
];

/// Board, dice and puzzle classics from around the world.
final List<_Entry> _classicGames = [
  _Entry(
    title: 'Air Hockey',
    subtitle: 'Slam the puck into the goal! Two players on one phone, or play the computer.',
    icon: Icons.sports_hockey,
    colors: const [Color(0xFF29B6F6), Color(0xFFFF5252)],
    scoreKey: 'air_hockey',
    howToPlay: 'Drag your paddle to hit the puck',
    tips: const [
      'Each player keeps to their own half of the table.',
      'Hit the puck while your paddle is moving for a harder shot.',
      'Bounce it off the side walls to get past the other paddle.',
      'First to 7 goals wins. Beating the computer on Hard scores the most.',
    ],
    build: (e) {
      final game = AirHockeyGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Score', '${game.hockey?.score[0] ?? 0} – ${game.hockey?.score[1] ?? 0}')]));
    },
  ),
  _Entry(
    title: 'Archery',
    subtitle: 'Ten arrows, a swaying sight and a tricky wind. How close to the gold can you get?',
    icon: Icons.adjust,
    colors: const [Color(0xFFFFD600), Color(0xFFE53935)],
    accent: const Color(0xFFE53935),
    scoreKey: 'archery',
    howToPlay: 'Press and hold to draw, drag to aim, let go to shoot',
    tips: const [
      'The sight steadies after a second, but your arm tires after four.',
      'The wind pushes arrows the way the flag points. Aim the other way to make up for it.',
      'The target moves back after 3, 6 and 8 arrows, and the wind gets stronger.',
      'The gold scores 10. The tiny inner ring is an X, worth a bonus.',
    ],
    build: (e) {
      final game = ArcheryGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Points', '${game.archery.total}/100'), ('X', '${game.archery.xCount}')]));
    },
  ),
  _Entry(
    title: 'Chess',
    subtitle: 'The classic battle of kings. Outthink the computer and checkmate its king.',
    icon: Icons.castle,
    colors: const [Color(0xFF3B5B4A), Color(0xFFD9C7A8)],
    accent: const Color(0xFF4F7A5F),
    scoreKey: 'chess',
    howToPlay: 'Tap a piece, then tap where to move',
    tips: const [
      'You play white and move first.',
      'Each capture scores its value: pawn 10, knight or bishop 30, rook 50, queen 90.',
      'Pawns that reach the far side become queens.',
      'Checkmate scores 300. A draw scores 50.',
    ],
    build: (e) {
      final game = ChessGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Taken', '${game.takenByPlayer.length}'),
          ('Lost', '${game.takenByComputer.length}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Reversi',
    subtitle: 'Trap the computer’s discs between yours to flip them. Most discs at the end wins.',
    icon: Icons.contrast,
    colors: const [Color(0xFF1F8A5B), Color(0xFF0F2A22)],
    scoreKey: 'reversi',
    howToPlay: 'Tap a dotted square to place a disc',
    tips: const [
      'Every move must flip at least one disc.',
      'Corners can never be flipped back. Grab them!',
      'Avoid the squares right next to an empty corner.',
      'Each disc you flip scores 1. Winning adds 100 plus 2 per disc ahead.',
    ],
    build: (e) {
      final game = ReversiGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Yours', '${game.reversi.count(1)}'),
          ('Computer', '${game.reversi.count(-1)}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Ludo',
    subtitle: 'Roll the die and race your four tokens home before three computer players.',
    icon: Icons.casino,
    colors: const [Color(0xFFE53935), Color(0xFF1E88E5)],
    scoreKey: 'ludo',
    howToPlay: 'Tap to roll, then tap a glowing token',
    tips: const [
      'Roll a 6 to bring a token out of your yard.',
      'Land on a rival to send it home. Stars and start squares are safe.',
      'A 6, a capture or getting home earns another roll.',
      'You need the exact number to reach home.',
    ],
    build: (e) {
      final game = LudoGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Home', '${game.ludo.homeCount(0)}/4'),
          ('Captures', '${game.captures}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Snakes & Ladders',
    subtitle: 'Climb the ladders, dodge the snakes, and be first to reach square 100.',
    icon: Icons.stairs,
    colors: const [Color(0xFF7CB342), Color(0xFFFFD9A0)],
    accent: const Color(0xFF558B2F),
    scoreKey: 'snakes_ladders',
    howToPlay: 'Tap to roll the die',
    tips: const [
      'Land at the bottom of a ladder to climb it.',
      'Land on a snake’s head and slide down to its tail.',
      'You need the exact roll for 100. Extra steps bounce back.',
      'Winning in fewer rolls scores more.',
    ],
    build: (e) {
      final game = SnakesLaddersGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Square', '${game.board.positions[0]}'),
          ('Ladders', '${game.ladders}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Dots & Boxes',
    subtitle: 'Take turns joining dots. Close a box to claim it and go again.',
    icon: Icons.grid_4x4,
    colors: const [Color(0xFF3FA9F5), Color(0xFFFF6B6B)],
    scoreKey: 'dots_boxes',
    howToPlay: 'Tap between two dots to draw a line',
    tips: const [
      'Drawing the fourth side of a box claims it and gives you another turn.',
      'Don’t draw the third side of a box. The computer will take it.',
      'Late in the game, give away the shortest chain you can.',
      'Each box scores 10. Winning adds 100 plus 5 per box ahead.',
    ],
    build: (e) {
      final game = DotsBoxesGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Yours', '${game.dots.score(1)}'),
          ('Computer', '${game.dots.score(-1)}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Sudoku',
    subtitle: 'Fill the grid so every row, column and box has 1 to 9. Each level gets harder.',
    icon: Icons.grid_3x3,
    colors: const [Color(0xFF7C5CFF), Color(0xFFF3F0FA)],
    scoreKey: 'sudoku',
    howToPlay: 'Tap a square, then tap a number',
    tips: const [
      'Every puzzle has exactly one answer, so you never need to guess.',
      'Three wrong numbers and the run is over.',
      'Finishing a row, column or box scores a bonus.',
      'Solve quickly for a time bonus, then try a harder grid.',
    ],
    build: (e) {
      final game = SudokuGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Level', '${game.level}'),
          ('Mistakes', '${game.mistakes}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Word Search',
    subtitle: 'Find the hidden words before time runs out. Themes switch between English and Malay.',
    icon: Icons.abc,
    colors: const [Color(0xFF8D6E63), Color(0xFFFFE57F)],
    scoreKey: 'word_search',
    howToPlay: 'Drag across a word, or tap its first and last letter',
    tips: const [
      'Words run across and down at first, then diagonally, then backwards too.',
      'Each word scores 10 per letter.',
      'Find them all for a level bonus plus 2 per second left.',
      'Run out of time and the game ends.',
    ],
    build: (e) {
      final game = WordSearchGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Level', '${game.level}'),
          ('Words', '${game.wordsFound}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Last Card',
    subtitle: 'Match colours and numbers, hit rivals with action cards, and be first to empty your hand.',
    icon: Icons.style,
    colors: const [Color(0xFFE53935), Color(0xFF1E88E5)],
    scoreKey: 'last_card',
    howToPlay: 'Tap a glowing card to play it, or tap the deck to draw',
    tips: const [
      'Match the top card’s colour, number or symbol. Wilds go on anything.',
      'Skip misses a turn, Reverse turns the table, +2 and +4 make the next player draw.',
      'Down to two cards? Tap Last Card! before you play, or draw 2.',
      'Win to score the points left in everyone else’s hand.',
    ],
    build: (e) {
      final game = LastCardGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Played', '${game.cardsPlayed}'),
          ('Left', '${game.table.hands[0].length}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Four in a Row',
    subtitle: 'Drop discs into the board and line up four before your opponent does.',
    icon: Icons.view_column,
    colors: const [Color(0xFF1F8A84), Color(0xFFFF6B6B)],
    scoreKey: 'four_in_a_row',
    howToPlay: 'Tap a column to drop a disc',
    tips: const [
      'Four in a line wins: across, down or diagonally.',
      'The middle column gives you the most ways to win.',
      'Watch for your opponent’s three in a row and block it.',
      'Beat the computer to score: harder levels and faster wins score more.',
    ],
    build: (e) {
      final game = FourInARowGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Moves', '${game.board.moves}'), ('Wins', '${game.wins}')]));
    },
  ),
  _Entry(
    title: 'Hartanah Tycoon',
    subtitle: 'Buy Malaysian towns, collect rent, build houses and make deals. Richest after 20 rounds wins.',
    icon: Icons.location_city,
    colors: const [Color(0xFF1F5A4C), Color(0xFFFFC93C)],
    scoreKey: 'hartanah',
    howToPlay: 'Roll, buy the towns you land on, then build and trade',
    tips: const [
      'Own every town of one colour to double its rent and start building.',
      'Four houses become a tower, with the biggest rent on the board.',
      'Use Trade to offer a town or cash for the town that finishes your set.',
      'Keep some cash: if you can’t pay, houses and towns are sold at half price.',
      'Nasib cards can help or hurt. Banjir sends you to the Traffic Jam for a turn.',
    ],
    build: (e) {
      final game = HartanahGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Place', game.finalRank == 0 ? '-' : '#${game.finalRank}'), ('Worth', '\$${game.logic.netWorth(0)}')]));
    },
  ),
  _Entry(
    title: 'Ultimate Tic-Tac-Toe',
    subtitle: 'Nine boards in one. Where you play decides where your opponent plays next.',
    icon: Icons.grid_on,
    colors: const [Color(0xFF3A4284), Color(0xFFFF6B6B)],
    scoreKey: 'ultimate_ttt',
    howToPlay: 'Tap a square in a glowing board',
    tips: const [
      'Three in a row wins a small board. Three small boards in a row wins the game.',
      'The square you pick sends your opponent to the matching board.',
      'If that board is already won or full, they can play anywhere.',
      'Beat the computer to score: harder levels and faster wins score more.',
    ],
    build: (e) {
      final game = UltimateTttGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Moves', '${game.board.moves}'), ('Wins', '${game.wins}')]));
    },
  ),
  _Entry(
    title: 'Reaction Duel',
    subtitle: 'Wait for green, then tap first! Two players on one phone, or beat the computer.',
    icon: Icons.bolt,
    colors: const [Color(0xFF2ECC71), Color(0xFFFF6B6B)],
    scoreKey: 'reaction_duel',
    howToPlay: 'Tap the moment the circle turns green',
    tips: const [
      'Two players: hold the phone flat between you. Red taps the bottom half, Blue the top.',
      'Tap before green and the point goes to your opponent.',
      'From round 3 an orange circle may flash first. It’s a trick: don’t tap!',
      'First to 5 wins. Against the computer, faster taps score more.',
    ],
    build: (e) {
      final game = ReactionDuelGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Score', '${game.match.points[0]} – ${game.match.points[1]}'), ('Best', game.match.bestMs[0] == null ? '-' : '${game.match.bestMs[0]} ms')]));
    },
  ),
  _Entry(
    title: 'Big Two',
    subtitle: 'Cap Sa against three computers. Beat the cards on the table and empty your hand first.',
    icon: Icons.style,
    colors: const [Color(0xFF0D4F3C), Color(0xFFD32F2F)],
    scoreKey: 'big_two',
    howToPlay: 'Tap cards to pick them, then Play or Pass',
    tips: const [
      'Order: 3 is lowest, then up to A, and 2 is highest. Suits: ♦ ♣ ♥ ♠.',
      'Match the table: a single, a pair, three of a kind or five cards.',
      'Five-card hands: straight < flush < full house < four of a kind < straight flush.',
      'Whoever holds 3♦ starts. Cards left at the end cost points.',
    ],
    build: (e) {
      final game = BigTwoGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Your points', '${game.logic.totals[0]}'), ('Rounds', '${game.logic.round}/${BigTwoGame.rounds}')]));
    },
  ),
  _Entry(
    title: 'Sea Battle',
    subtitle: 'Hunt down the computer’s hidden fleet before it finds yours.',
    icon: Icons.directions_boat,
    colors: const [Color(0xFF1565C0), Color(0xFF0B3C5D)],
    scoreKey: 'sea_battle',
    howToPlay: 'Tap a square in the enemy waters to fire',
    tips: const [
      'Shuffle your fleet until you like it, then start.',
      'A hit glows orange. Fire next to it to find the rest of the ship.',
      'Ships never touch each other, so the squares around a sunk ship are empty.',
      'Win with fewer shots for a bigger score.',
    ],
    build: (e) {
      final game = SeaBattleGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Shots', '${game.shots}'), ('Hits', '${game.hitsMade}')]));
    },
  ),
];

/// Different ways to play Last Card, each with its own best score.
final List<_Entry> _lastCardVariants = [
  _variant(
    title: 'Last Card: Light & Dark',
    subtitle: 'Two-sided cards. Play a Flip and the whole table turns to the harsher dark side.',
    icon: Icons.flip,
    colors: const [Color(0xFF7E57C2), Color(0xFFFBC02D)],
    variant: LcVariant.lightDark,
    tips: const [
      'Light side: +1, Skip, Reverse, Wild and Wild +2.',
      'Dark side: +5, Skip Everyone, and Wild Draw Colour (draw until you get the chosen colour).',
      'A Flip card turns every card over, in every hand and on the table.',
      'You can see the other side of your rivals’ cards. Use it!',
    ],
  ),
  _variant(
    title: 'Last Card: Savage',
    subtitle: 'No mercy: +6, +10, stacking, and anyone holding 25 cards is knocked out.',
    icon: Icons.local_fire_department,
    colors: const [Color(0xFFD50000), Color(0xFF212121)],
    variant: LcVariant.savage,
    tips: const [
      'Draw cards stack: answer a +2 with a +2 or bigger, and the next player takes the lot.',
      'Can’t play? Keep drawing until something fits.',
      'Skip Everyone gives you another turn; Discard All drops every card of that colour.',
      '7 swaps hands, 0 passes them on. Reach 25 cards and you’re out.',
    ],
  ),
  _variant(
    title: 'Last Card: Wild Frenzy',
    subtitle: 'Every card is wild. No matching: it’s all about when to strike.',
    icon: Icons.auto_awesome,
    colors: const [Color(0xFF263238), Color(0xFFEC407A)],
    variant: LcVariant.allWild,
    tips: const [
      'Any card can go on any card.',
      'Double Skip misses two players; Targeted +2 hits whoever you choose.',
      'Swap Hands trades your hand with any player.',
      'Hold your attacks for whoever is closest to winning.',
    ],
  ),
  _variant(
    title: 'Last Card: Swap 7-0',
    subtitle: 'Classic rules with a twist: 7 swaps hands, 0 passes everyone’s hand along.',
    icon: Icons.swap_horiz,
    colors: const [Color(0xFF1E88E5), Color(0xFF43A047)],
    variant: LcVariant.swap70,
    tips: const [
      'Play a 7 and swap hands with the player you pick.',
      'Play a 0 and every hand moves to the next player.',
      'A big hand can be a weapon: swap it away just before someone wins.',
      'Everything else is classic Last Card.',
    ],
  ),
  _variant(
    title: 'Last Card: Jump-In',
    subtitle: 'Hold an exact copy of the top card? Slam it down, even when it’s not your turn.',
    icon: Icons.bolt,
    colors: const [Color(0xFFFFB300), Color(0xFFE53935)],
    variant: LcVariant.jumpIn,
    tips: const [
      'Same colour and same number or symbol as the top card? Tap it any time.',
      'Play carries on from you, so jumping in can skip whole turns.',
      'Be quick: the computers jump in too.',
      'Each jump-in scores a bonus 10.',
    ],
  ),
  _variant(
    title: 'Last Card: Stacking',
    subtitle: 'Hit with a +2? Pass it on with a +2 or +4 and let the pile grow.',
    icon: Icons.layers,
    colors: const [Color(0xFF00897B), Color(0xFF1E88E5)],
    variant: LcVariant.stacking,
    tips: const [
      'Answer a +2 with a +2 or a +4. Answer a +4 with a +4.',
      'The player who can’t stack takes the whole pile and misses a turn.',
      'Tap the deck to take the stack when you have nothing to add.',
      'Every card a rival takes from your stack scores 5.',
    ],
  ),
  _variant(
    title: 'Last Card: Draw Till You Play',
    subtitle: 'No match? Keep drawing until something fits. Hands can get big!',
    icon: Icons.all_inclusive,
    colors: const [Color(0xFF5E35B1), Color(0xFF26A69A)],
    variant: LcVariant.drawUntil,
    tips: const [
      'When you can’t play, tap the deck once: you draw until a card fits.',
      'You can play that card straight away, or pass.',
      'Everything else is classic Last Card.',
      'Save your wilds: they’re your way out of a long draw.',
    ],
  ),
];

_Entry _variant({
  required String title,
  required String subtitle,
  required IconData icon,
  required List<Color> colors,
  required LcVariant variant,
  required List<String> tips,
}) {
  final key = LastCardGame.scoreKeyFor(variant);
  return _Entry(
    title: title,
    subtitle: subtitle,
    icon: icon,
    colors: colors,
    scoreKey: key,
    howToPlay: 'Tap a glowing card to play it, or tap the deck to draw',
    tips: tips,
    build: (e) {
      final game = LastCardGame(variant: variant);
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Played', '${game.cardsPlayed}'),
          ('Left', '${game.table.hands[0].length}'),
        ]),
      );
    },
  );
}

/// Puzzles you solve by thinking (and drawing).
final List<_Entry> _brainPuzzles = [
  _Entry(
    title: 'Draw It Out',
    subtitle: 'Draw lines that become real objects. Bridges, ramps and pendulums solve 32 physics puzzles.',
    icon: Icons.draw,
    colors: const [Color(0xFF1E4FD8), Color(0xFFBFD7EA)],
    scoreKey: 'draw_it_out',
    howToPlay: 'Draw with your finger. Lift it and your drawing becomes solid.',
    tips: const [
      'Read the sticky note: that’s what you need to make happen.',
      'Nothing moves until you finish your first line.',
      'Start a line on a red pin and it swings like a pendulum.',
      'Fewer lines and less ink earn more stars. Stuck? Tap Hint.',
    ],
    build: (e) {
      final game = DrawItOutGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Solved', '${game.solvedCount}/${game.levels.length}'),
          ('Stars', '${game.totalStars}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Fold & Punch',
    subtitle: 'Watch the paper fold and get punched, then pick what it looks like opened out.',
    icon: Icons.content_cut,
    colors: const [Color(0xFF2F6B4F), Color(0xFFD6E8F7)],
    scoreKey: 'fold_punch',
    howToPlay: 'Watch the folds, then tap the right unfolded sheet',
    tips: const [
      'Every fold doubles the holes: each one gets a mirror twin across the fold.',
      'Undo the folds in your head, last fold first.',
      'Tap the folded sheet to watch the folds again.',
      'Three wrong answers and you’re out. Streaks score extra.',
    ],
    build: (e) {
      final game = FoldPunchGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Round', '${game.round}'), ('Right', '${game.correctCount}')]));
    },
  ),
  _Entry(
    title: 'Kucing Snack',
    subtitle: 'Snip the strings so the fish snack swings into the hungry cat’s mouth.',
    icon: Icons.pets,
    colors: const [Color(0xFFFFA040), Color(0xFFF6E7C8)],
    accent: const Color(0xFFE07B20),
    scoreKey: 'kucing_snack',
    howToPlay: 'Swipe across a string to cut it. Tap a bubble to pop it.',
    tips: const [
      'Let the snack swing first. When you cut matters!',
      'Bubbles float the snack up; hooks grab it as it passes.',
      'Watch out for spikes.',
      'Collect all three stars for the best score.',
    ],
    build: (e) {
      final game = KucingSnackGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Level', '${game.levelIndex + 1}'), ('Stars', '${game.totalStars}')]));
    },
  ),
  _Entry(
    title: 'Lantern Lights',
    subtitle: 'Tap a lantern to flip it and its neighbours. Put every lantern out.',
    icon: Icons.lightbulb,
    colors: const [Color(0xFFFF8A3D), Color(0xFF2A1F4A)],
    scoreKey: 'lanterns',
    howToPlay: 'Tap lanterns until they are all dark',
    tips: const [
      'Each tap flips the lantern and the ones above, below, left and right.',
      'Tapping the same lantern twice undoes it.',
      'Match the best number of moves for a perfect score.',
      'Stuck? Hint shows a lantern from the shortest answer.',
    ],
    build: (e) {
      final game = LanternsGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Night', '${game.level}'), ('Hints', '${game.hintsUsed}')]));
    },
  ),
  _Entry(
    title: 'Tower of Hanoi',
    subtitle: 'Move the whole stack to the last peg, never a big disc on a small one.',
    icon: Icons.stacked_bar_chart,
    colors: const [Color(0xFF8D6E63), Color(0xFFF2E6D0)],
    accent: const Color(0xFF6D4C41),
    scoreKey: 'hanoi',
    howToPlay: 'Tap a peg to lift its top disc, then tap where it goes',
    tips: const [
      'Only the top disc of a peg can move.',
      'A disc can only go on an empty peg or a bigger disc.',
      'The best answer for n discs takes 2ⁿ − 1 moves.',
      'Hint shows the best next move.',
    ],
    build: (e) {
      final game = HanoiGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Tower', '${game.level}'), ('Moves', '${game.hanoi.moves}')]));
    },
  ),
  _Entry(
    title: 'Make 24',
    subtitle: 'Combine four numbers with + − × ÷ to make exactly 24. Beat the clock!',
    icon: Icons.calculate,
    colors: const [Color(0xFF2E5A44), Color(0xFFFFE08A)],
    scoreKey: 'make24',
    howToPlay: 'Tap a number, an operation, then another number',
    tips: const [
      'Each step joins two numbers into one, until one is left.',
      'Fractions are fine along the way: 8 ÷ 3 × 3 is still 8.',
      'Every deal can be solved. Skip costs 10 seconds and shows an answer.',
      'Solve several in a row for a streak bonus.',
    ],
    build: (e) {
      final game = Make24Game();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Solved', '${game.solved}')]));
    },
  ),
  _Entry(
    title: 'Code Breaker',
    subtitle: 'Crack the secret colour code. Every guess gives you a clue.',
    icon: Icons.lock_open,
    colors: const [Color(0xFF6D4C41), Color(0xFFFDD835)],
    accent: const Color(0xFF8D6E63),
    scoreKey: 'code_breaker',
    howToPlay: 'Tap colours to fill the row, then press Check',
    tips: const [
      'A dark pin means one peg is the right colour in the right spot.',
      'A white pin means one peg is the right colour but in the wrong spot.',
      'The pins do not tell you which peg they mean. That is the puzzle!',
      'Levels add repeated colours, then more pegs, then fewer tries. Fail 3 codes and the game ends.',
    ],
    build: (e) {
      final game = CodeBreakerGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Cracked', '${game.cb.cracked}'), ('Level', '${game.cb.level}')]));
    },
  ),
  _Entry(
    title: 'Echo Lights',
    subtitle: 'Watch the pads light up, then tap them back in the same order. How long can you go?',
    icon: Icons.blur_circular,
    colors: const [Color(0xFF43A047), Color(0xFF1E88E5)],
    scoreKey: 'echo_lights',
    howToPlay: 'Watch the pattern, then tap the pads in the same order',
    tips: const [
      'Each round adds one more light to the end of the pattern.',
      'Every pad has its own sound. Listening helps you remember!',
      'The pattern plays faster as the rounds go on.',
      'One wrong pad, or 5 seconds without a tap, ends the game.',
    ],
    build: (e) {
      final game = EchoLightsGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Round', '${game.echo.round}')]));
    },
  ),
  _Entry(
    title: 'Math Sprint',
    subtitle: 'Quick sums against the clock. Every 5 right answers the questions get harder.',
    icon: Icons.bolt,
    colors: const [Color(0xFF14213D), Color(0xFFFFD447)],
    accent: const Color(0xFF3A6FD8),
    scoreKey: 'math_sprint',
    howToPlay: 'Type the answer on the number pad',
    tips: const [
      'Your answer is checked as soon as it has enough digits.',
      'Starts with adding, then takeaway, times and divide.',
      'A wrong answer costs 3 seconds and breaks your streak.',
      'Higher levels and longer streaks score more per answer.',
    ],
    build: (e) {
      final game = MathSprintGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Right', '${game.sprint.correct}'),
          ('Level', '${game.sprint.level}'),
          ('Best streak', '${game.sprint.bestStreak}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Colour Trap',
    subtitle: 'The word says RED but the ink is blue. Tap the ink colour, fast, before your brain trips you up!',
    icon: Icons.palette,
    colors: const [Color(0xFFFF4D4D), Color(0xFF2E2A45)],
    accent: const Color(0xFFC07BFF),
    scoreKey: 'colour_trap',
    howToPlay: 'Tap the colour of the ink, not the word',
    tips: const [
      'You have 3 lives. A wrong tap, or too slow, loses one.',
      'Each card has a timer bar, and it gets shorter every level.',
      'Watch the rule above the card: sometimes it says tap the WORD.',
      'From level 5 there are six colours; from level 7 the buttons move.',
    ],
    build: (e) {
      final game = ColourTrapGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Right', '${game.trap.correct}'),
          ('Level', '${game.trap.level}'),
          ('Best streak', '${game.trap.bestStreak}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'N-Back',
    subtitle: 'Squares light up one by one. Tap MATCH when one is the same as N steps back. How high can N go?',
    icon: Icons.psychology,
    colors: const [Color(0xFF4FC3F7), Color(0xFF10233A)],
    accent: const Color(0xFF26A69A),
    scoreKey: 'n_back',
    howToPlay: 'Tap MATCH when the square is the same as N steps back',
    tips: const [
      'Start at 1-back: the same square as the one just before.',
      'Pass a round with up to 3 mistakes and N goes up by one.',
      'Say the squares to yourself under your breath to keep track.',
      'Fail a round and you lose one of three lives.',
    ],
    build: (e) {
      final game = NBackGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Best N', '${game.run.bestN}'),
          ('Found', '${game.run.totalHits}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Water Jugs',
    subtitle: 'Only a 5 litre jug and a 3 litre jug, but you need exactly 4 litres. Pour your way through 20 puzzles.',
    icon: Icons.water_drop,
    colors: const [Color(0xFF3FA9F5), Color(0xFF15334A)],
    scoreKey: 'water_jugs',
    howToPlay: 'Tap a jug, then the jug to pour into',
    tips: const [
      'A pour stops when the jug is empty or the other one is full.',
      'Fill and Empty use the tap; some levels have no tap.',
      'Solve in the fewest moves for 3 stars. A hint costs your stars.',
      'Your level is saved: come back any time.',
    ],
    build: (e) {
      final game = WaterJugsGame();
      return e.screen(game, hud: StatusPill(game.status));
    },
  ),
  _Entry(
    title: 'Shape Turn',
    subtitle: 'Is it the same shape, just turned, or its mirror image? Spin it in your head before time runs out.',
    icon: Icons.rotate_90_degrees_ccw,
    colors: const [Color(0xFF7C4DFF), Color(0xFF1E1840)],
    accent: const Color(0xFFB388FF),
    scoreKey: 'shape_turn',
    howToPlay: 'Is the shape turned, or mirrored?',
    tips: const [
      'You have 3 lives. A wrong tap, or too slow, loses one.',
      'A mirror image can never be turned to fit, however you spin it.',
      'From level 5, pick the one shape out of three that matches.',
      'Get one wrong and watch the shape turn back to see why.',
    ],
    build: (e) {
      final game = ShapeTurnGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Right', '${game.turn.correct}'),
          ('Level', '${game.turn.level}'),
          ('Best streak', '${game.turn.bestStreak}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Quick Count',
    subtitle: 'Dots flash for a blink. How many were there? No time to count one by one!',
    icon: Icons.grain,
    colors: const [Color(0xFFFFB300), Color(0xFF2B2110)],
    accent: const Color(0xFFFFD54F),
    scoreKey: 'quick_count',
    howToPlay: 'Watch the dots, then pick how many',
    tips: const [
      'You have 3 lives. A wrong answer loses one.',
      'Look for little groups of 2, 3 and 4, then add them up.',
      'From level 5 there are two colours. Count only the one asked for.',
      'Take your time to answer. Only the flash is fast.',
    ],
    build: (e) {
      final game = QuickCountGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Right', '${game.count.correct}'),
          ('Level', '${game.count.level}'),
          ('Best streak', '${game.count.bestStreak}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Kira Duit',
    subtitle: 'Run the stall! Pay the exact price, then give customers the right baki in ringgit and sen.',
    icon: Icons.payments,
    colors: const [Color(0xFF2E9E5B), Color(0xFF13261B)],
    accent: const Color(0xFF7CFFB2),
    scoreKey: 'kira_duit',
    howToPlay: 'Tap notes and coins to make the exact amount',
    tips: const [
      'Tap money in the tray to put it on the counter; tap it on the counter to take it back.',
      'From level 4 the customer pays with a note. Work out the baki yourself!',
      'Use as few notes and coins as you can for a Tepat! bonus.',
      'If a customer waits too long they walk off and you lose a life.',
    ],
    build: (e) {
      final game = KiraDuitGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Served', '${game.stall.served}'),
          ('Level', '${game.stall.level}'),
          ('Tepat!', '${game.stall.tepat}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Lava Leap',
    subtitle: 'The lava is rising! Type the word on the next block to jump up to it.',
    icon: Icons.keyboard,
    colors: const [Color(0xFFFF5722), Color(0xFF1A0F14)],
    accent: const Color(0xFFFF6A00),
    scoreKey: 'lava_leap',
    howToPlay: 'Type the word shown on the next block',
    tips: const [
      'Finish a word and you jump to that block.',
      'The lava rises faster the higher you climb.',
      'Every 10 blocks the words get longer.',
      'Wrong letters just flash red. Words with no mistakes score extra.',
    ],
    build: (e) {
      final game = LavaLeapGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Height', '${game.leap.at}'),
          ('Speed', '${game.wpm} wpm'),
          ('Perfect', '${game.leap.perfectWords}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Zombie Typer',
    subtitle: 'Zombies are coming for your fence! Type the word on each one to stop it.',
    icon: Icons.sentiment_very_dissatisfied,
    colors: const [Color(0xFF2E7D32), Color(0xFF16241A)],
    accent: const Color(0xFF7CB342),
    scoreKey: 'zombie_typer',
    howToPlay: 'Type the word on a zombie to stop it',
    tips: const [
      'Your first letter picks the zombie, so finish its word before starting another.',
      'Fast little zombies have short words. Big ones have long words but walk slowly.',
      'Each zombie that reaches the fence costs a heart. Lose 3 and it is over.',
      'Clear a wave for a bonus. Each wave brings more zombies.',
    ],
    build: (e) {
      final game = ZombieTyperGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Wave', '${game.zt.wave}'), ('Stopped', '${game.zt.stopped}')]));
    },
  ),
  _Entry(
    title: 'Word Rain',
    subtitle: 'Words fall like rain. Type them to pop them before they fill your bucket.',
    icon: Icons.water_drop,
    colors: const [Color(0xFF29B6F6), Color(0xFF1B2838)],
    accent: const Color(0xFF0288D1),
    scoreKey: 'word_rain',
    howToPlay: 'Type a falling word to pop it',
    tips: const [
      'Your first letter picks the drop, and the lowest one goes first.',
      '❄️ Ice drops freeze the rain for 3 seconds.',
      '☀️ Sun drops pop every word on screen.',
      'Five drops in the bucket and the game ends. The rain keeps getting faster.',
    ],
    build: (e) {
      final game = WordRainGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Popped', '${game.rain.popped}'), ('Lasted', '${game.rain.time.floor()}s')]));
    },
  ),
  _Entry(
    title: 'Word Guess',
    subtitle: 'Find the hidden 5-letter word in 6 tries. Colours tell you how close you are.',
    icon: Icons.grid_view,
    colors: const [Color(0xFF43A047), Color(0xFFF59E0B)],
    scoreKey: 'word_guess',
    howToPlay: 'Type a 5-letter word and press ⏎',
    tips: const [
      'Green: right letter in the right spot.',
      'Orange: the letter is in the word, but somewhere else.',
      'Grey: the letter is not in the word.',
      'Fewer guesses score more. Miss 3 words and the game ends.',
    ],
    build: (e) {
      final game = WordGuessGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Solved', '${game.wg.solved}')]));
    },
  ),
  _Entry(
    title: 'Word Chain',
    subtitle: 'Take turns with the computer. Each word starts with the last letter of the one before.',
    icon: Icons.link,
    colors: const [Color(0xFF26A69A), Color(0xFF7E57C2)],
    scoreKey: 'word_chain',
    howToPlay: 'Type a word that starts with the shown letter, then press ⏎',
    tips: const [
      'Words need 3 letters or more and cannot be used twice.',
      'You have 15 seconds each turn. Run out and you lose a heart.',
      'Long words score more. End on a hard letter like X or Z to trap the computer!',
      'Take all 3 of the computer\'s hearts to win.',
    ],
    build: (e) {
      final game = WordChainGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Chain', '${game.wc.chain.length} words')]));
    },
  ),
  _Entry(
    title: 'Typing Race',
    subtitle: 'Type the sentence to drive your car. Beat the computer cars to the finish line!',
    icon: Icons.directions_car_filled,
    colors: const [Color(0xFFFFC107), Color(0xFF263238)],
    accent: const Color(0xFFFFA000),
    scoreKey: 'typing_race',
    howToPlay: 'Type the highlighted letters, spaces too',
    tips: const [
      'Every right letter moves your car forward.',
      'A wrong key flashes red. Type the right one to keep going.',
      'Finish in the top 3 to go on to the next race. The cars get faster each time.',
      'You score by place, plus 2 points for each word per minute.',
    ],
    build: (e) {
      final game = TypingRaceGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Races', '${game.race.race}'),
          ('Wins', '${game.racesWon}'),
          ('Top speed', '${game.bestWpm.round()} wpm'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Anagram Scramble',
    subtitle: 'The letters are all mixed up! Put them back in order before time runs out.',
    icon: Icons.shuffle,
    colors: const [Color(0xFF1E3A34), Color(0xFFF2D49B)],
    accent: const Color(0xFF26A69A),
    scoreKey: 'anagram',
    howToPlay: 'Tap the letters in order to spell a word',
    tips: const [
      'Any real word that uses every letter counts: ACT is fine for CAT.',
      'Tap a placed letter to take it back. Shuffle mixes the letters again.',
      'Each word adds 4 seconds. Every 3 words, the words get one letter longer.',
      'A hint places the next letter but lowers the points for that word.',
    ],
    build: (e) {
      final game = AnagramGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Solved', '${game.anagram.solved}'), ('Longest', '${game.anagram.length} letters')]));
    },
  ),
  _Entry(
    title: 'Letter Grid',
    subtitle: 'Shake 16 letter dice, then drag across touching letters to find as many words as you can in 2 minutes.',
    icon: Icons.casino,
    colors: const [Color(0xFF8E5532), Color(0xFFF6EBDD)],
    accent: const Color(0xFFE8833A),
    scoreKey: 'letter_grid',
    howToPlay: 'Drag across touching letters, then lift to play the word',
    tips: const [
      'Letters can join sideways, up, down or diagonally.',
      'Each die can only be used once in a word.',
      'Words need 3 letters or more. Longer words score much more.',
      'Slide back onto the last letter to undo it.',
      'Stuck? Shake once for a fresh grid. Your words stay.',
    ],
    build: (e) {
      final game = LetterGridGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Words', '${game.found.length}'),
          ('Longest', game.longestFound.isEmpty ? '-' : game.longestFound.toUpperCase()),
          if (game.bestMissed != null) ('You missed', game.bestMissed!.toUpperCase()),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Spell It',
    subtitle: 'A picture shows a word. Spell it in English or Bahasa Melayu before time runs out.',
    icon: Icons.spellcheck,
    colors: const [Color(0xFF2B1B4A), Color(0xFFFFE066)],
    accent: const Color(0xFF7E57C2),
    scoreKey: 'spell_it',
    howToPlay: 'Type the word on the keyboard',
    tips: const [
      'Wrong letters flash red. Just try another one.',
      'Words get longer every 3 words.',
      'No mistakes and no hints earns a Perfect bonus.',
      'Each word adds 2 seconds. Skipping costs 5.',
    ],
    build: (e) {
      final game = SpellItGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([
          ('Words', '${game.spell?.wordsDone ?? 0}'),
          ('Perfect', '${game.spell?.perfect ?? 0}'),
        ]),
      );
    },
  ),
  _Entry(
    title: 'Tangram',
    subtitle: 'Fit all seven pieces into the dark silhouette. Eight shapes to solve.',
    icon: Icons.change_history,
    colors: const [Color(0xFF4A3B70), Color(0xFFFF6B6B)],
    scoreKey: 'tangram',
    howToPlay: 'Drag pieces into the shape and tap one to turn it',
    tips: const [
      'All seven pieces are used in every shape, with no overlaps.',
      'A piece snaps in when it is in the right spot and turned the right way.',
      'Start with the two big triangles: they only fit in a few places.',
      'Quicker solves score more. Each hint costs 25 points.',
    ],
    build: (e) {
      final game = TangramGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Solved', '${game.solvedCount}/${tanPuzzles.length}')]));
    },
  ),
  _Entry(
    title: 'Cup Shuffle',
    subtitle: 'A ball hides under a cup. Follow it through the shuffle and pick the right one.',
    icon: Icons.sports_baseball,
    colors: const [Color(0xFF2E7D5B), Color(0xFFE53935)],
    scoreKey: 'cup_shuffle',
    howToPlay: 'Watch the ball, follow its cup, then tap it',
    tips: const [
      'Keep your eyes on one cup only. Ignore the others.',
      'Every level the cups swap more times, and faster.',
      'A 4th cup joins at level 5 and a 5th at level 10.',
      'Three wrong picks and the game ends. Three right in a row starts a streak bonus.',
    ],
    build: (e) {
      final game = CupShuffleGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Level', '${game.bestLevel}')]));
    },
  ),
  _Entry(
    title: 'Draw the Bridge',
    subtitle: 'Draw bridges and ramps that stay put, then press GO and drive the car to the flag.',
    icon: Icons.directions_car,
    colors: const [Color(0xFF1E3A8A), Color(0xFF8FD3FF)],
    scoreKey: 'draw_bridge',
    howToPlay: 'Draw with your finger, then tap GO!',
    tips: const [
      'Your lines stay fixed in place, like real bridges.',
      'Avoid steep slopes and sharp bends, or the car may flip.',
      'Red striped areas don’t take ink. Spikes wreck the car.',
      'Less ink earns more stars. A hint costs you the third star.',
    ],
    build: (e) {
      final game = DrawBridgeGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Levels', '${game.solvedCount}/${game.levels.length}'), ('Stars', '${game.totalStars}')]));
    },
  ),
  _Entry(
    title: 'Matchstick Puzzle',
    subtitle: 'The sum is wrong! Move one or two matches to make it true.',
    icon: Icons.local_fire_department,
    colors: const [Color(0xFF3D2A1C), Color(0xFFE8C07D)],
    scoreKey: 'matchstick',
    howToPlay: 'Tap a match to pick it up, then tap where it goes',
    tips: const [
      'Digits are made like a digital clock: 8 uses all seven matches.',
      'You can move a match from a number into the + or − sign, and back.',
      'There can be more than one right answer. Any true sum counts.',
      'Hint shows a move but halves your points. Skip if you’re stuck.',
    ],
    build: (e) {
      final game = MatchstickGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Solved', '${game.solvedCount}/${matchPuzzles.length}')]));
    },
  ),
  _Entry(
    title: 'Maze Runner',
    subtitle: 'Swipe through a fresh maze to the exit before the clock runs out. Coins add time.',
    icon: Icons.route,
    colors: const [Color(0xFF14202E), Color(0xFF7FB3FF)],
    scoreKey: 'maze_runner',
    howToPlay: 'Swipe to run down a corridor. Keep swiping to turn.',
    tips: const [
      'You keep running until a corner or a junction, so one swipe goes far.',
      'Swipe again while running to take the next turn.',
      'Coins sit at dead ends and add 3 seconds each. Worth it if close!',
      'Some later mazes are dark: you only see around you.',
    ],
    build: (e) {
      final game = MazeRunnerGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Mazes', '${game.mazesDone}'), ('Coins', '${game.coinsTaken}')]));
    },
  ),
  _Entry(
    title: 'Block Puzzle',
    subtitle: 'Drag shapes onto the 10×10 board. Fill rows and columns to clear them.',
    icon: Icons.grid_view,
    colors: const [Color(0xFF1E2A44), Color(0xFFFFC93C)],
    scoreKey: 'block_puzzle',
    howToPlay: 'Drag a shape from the tray onto the board',
    tips: const [
      'A full row or column clears. Clear several at once for a big bonus.',
      'Clear lines turn after turn to build a streak.',
      'Keep space for the big 3×3 square and the long 5-block lines.',
      'Faded shapes in the tray don’t fit anywhere right now.',
    ],
    build: (e) {
      final game = BlockPuzzleGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Lines', '${game.board.linesCleared}')]));
    },
  ),
  _Entry(
    title: 'Lights Out',
    subtitle: 'Each tap flips a lamp and its neighbours. Switch every lamp off in as few taps as you can.',
    icon: Icons.lightbulb,
    colors: const [Color(0xFF141A33), Color(0xFFFFC94A)],
    accent: const Color(0xFF3A4A8C),
    scoreKey: 'lights_out',
    howToPlay: 'Tap a lamp to flip it and the four lamps beside it',
    tips: const [
      'Every board can be switched off.',
      'Reach the Goal number of taps for 3 stars.',
      'Tapping the same lamp twice undoes it, so order never matters.',
      'Try clearing one row at a time: tap the lamp under each lit one.',
      'Hints show the best lamp to tap next, but cap that level at 2 stars.',
    ],
    build: (e) {
      final game = LightsOutGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([('Levels', '${game.stars.length}'), ('Stars', '${game.totalStars}')]),
      );
    },
  ),
  _Entry(
    title: 'Loop Line',
    subtitle: 'Draw one closed loop between the dots. Each number tells how many of its sides the loop uses.',
    icon: Icons.all_inclusive,
    colors: const [Color(0xFF2E3A59), Color(0xFF3D7BF7)],
    scoreKey: 'loop_line',
    howToPlay: 'Tap between dots to draw a line, or drag along the dots',
    tips: const [
      'The loop never crosses itself or branches.',
      'A 0 means none of its sides are used; cross them off.',
      'Tap a line again to mark it with an X, a third time to clear it.',
      'Numbers turn grey when they’re done and red when there are too many lines.',
      'Solve fast for a time bonus. Hints fix one wrong or missing line.',
    ],
    build: (e) {
      final game = LoopLineGame();
      return e.screen(game, hud: StatusPill(game.status), results: () => _ResultStats([('Loops', '${game.solvedCount}/${game.puzzles.length}')]));
    },
  ),
];

/// Every game, for counting best scores.
/// Games for a group passing one phone round, shown on the Friends tab.
final List<_Entry> _passPhoneGames = [
  _Entry(
    title: 'Werewolf',
    subtitle: 'One phone, one narrator, 5 to 20 players. Find the werewolves before they find you!',
    icon: Icons.nightlight_round,
    colors: const [Color(0xFF3949AB), Color(0xFF0D1030)],
    scoreKey: 'werewolf',
    howToPlay: 'One friend is the narrator and reads from the phone',
    tips: const [
      'Pass the phone round once so everyone sees their role in secret.',
      'At night the narrator calls each role; point silently.',
      'By day, argue and vote someone out.',
      'The Tanner wins only if the village votes them out!',
    ],
    build: (e) => const WerewolfScreen(),
  ),
  _Entry(
    title: 'Imposter Word',
    subtitle: '3 to 10 players. Everyone gets a secret word, but the imposter\'s is a little different. Find them!',
    icon: Icons.theater_comedy,
    colors: const [Color(0xFF00897B), Color(0xFF263238)],
    scoreKey: 'imposter_word',
    howToPlay: 'Pass the phone so everyone sees their word, give one clue each, then vote',
    tips: const [
      'Hold to see your word, then let go before passing the phone.',
      'The imposter isn\'t told (unless you switch on Imposter knows). If the clues don\'t match your word, it might be you!',
      'Give clues that are clear but not too obvious.',
      'Vote someone out each round. Find every imposter to win.',
    ],
    build: (e) => const ImposterWordScreen(),
  ),
  _Entry(
    title: 'Clue Cards',
    subtitle: '4 or more players. Give clues, take turns, guess the word first!',
    icon: Icons.style,
    colors: const [Color(0xFF00897B), Color(0xFF0F2A2E)],
    scoreKey: 'clue_cards',
    howToPlay: 'Pick a category. Two clue-givers see the word, then take turns giving clues to their partners',
    tips: const [
      'Guessers, look away until the word is hidden.',
      'Clue-givers take turns, one clue each. Never say the word!',
      'The first pair to guess wins the card.',
      'Swap who gives clues, or let others play, whenever you like.',
    ],
    build: (e) => const ClueCardsScreen(),
  ),
  _Entry(
    title: 'Mafia',
    subtitle: 'One phone, one host, 5 to 20 players. Find the Mafia before they take over the town!',
    icon: Icons.local_police,
    colors: const [Color(0xFFC62828), Color(0xFF1A1014)],
    scoreKey: 'mafia',
    howToPlay: 'One friend is the host and reads from the phone',
    tips: const [
      'Pass the phone round once so everyone sees their role in secret.',
      'At night the host calls each role; point silently.',
      'The Godfather looks innocent to the Detective.',
      'By day, argue and vote someone out.',
    ],
    build: (e) => const WerewolfScreen(theme: WTheme.mafia),
  ),
  _Entry(
    title: 'Kutip Kelapa',
    subtitle: 'Pick coconuts or climb down. Pick the same number twice and you fall! Play with friends on one phone.',
    icon: Icons.forest,
    colors: const [Color(0xFF6D8B3A), Color(0xFF2E3B1F)],
    scoreKey: 'kutip_kelapa',
    howToPlay: 'Petik to take a coconut, Turun to bank your points',
    tips: const [
      'Two of the same number and you fall: 0 points this round.',
      'Collect 7 different numbers for a +15 bonus.',
      'Hujan stops a player, Ribut makes them pick 3, Tangga saves you once.',
      'Pass the phone when it says so. First to 200 wins!',
    ],
    build: (e) {
      final game = KutipKelapaGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () {
          final m = game.match;
          return _ResultStats([
            ('Winner', m == null || m.winners.isEmpty ? '-' : m.winners.map(game.nameOf).join(' & ')),
            ('Top score', m == null ? '-' : '${m.seats.map((s) => s.total).reduce((a, b) => a > b ? a : b)}'),
          ]);
        },
      );
    },
  ),
  _Entry(
    title: 'Hot Potato',
    subtitle: 'A party game for 2 to 8. Shout an answer, tap the potato and pass the phone before it explodes!',
    icon: Icons.local_fire_department,
    colors: const [Color(0xFFFF7A2F), Color(0xFF2A1B3D)],
    scoreKey: 'hot_potato',
    howToPlay: 'Shout an answer, tap the potato until the dots fill, then pass the phone',
    tips: const [
      'Sit in a circle. The potato always goes to the next player.',
      'Shout an answer to the prompt while you tap.',
      'The potato jumps after every tap, so keep your eyes on it.',
      'The fuse is hidden. Faster ticking means it’s close!',
      'Get burned 3 times and you’re out. Last one standing wins.',
    ],
    build: (e) {
      final game = HotPotatoGame();
      return e.screen(
        game,
        hud: StatusPill(game.status),
        results: () => _ResultStats([('Winner', game.match.winner == null ? '-' : game.nameOf(game.match.winner!)), ('Passes', '${game.match.passes}')]),
      );
    },
  ),
];

/// Games two people can play face to face on one phone. They live in the
/// Games tab too, so they're found by title.
const List<String> _faceToFaceTitles = ['Air Hockey', 'Reaction Duel', 'Four in a Row', 'Ultimate Tic-Tac-Toe', 'Lompat Getah'];

List<_Entry> get _faceToFaceGames => [
  for (final t in _faceToFaceTitles) [..._games, ..._malaysianGames, ..._classicGames].firstWhere((e) => e.title == t),
];

List<_Entry> get _allGames => [..._games, ..._malaysianGames, ..._classicGames, ..._lastCardVariants, ..._brainPuzzles, ..._passPhoneGames];

/// The three sections of the home screen.
enum HomeTab { games, mystery, cooking, friends }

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

  /// Which side of the Games | Mystery | Cooking switch is showing.
  HomeTab _tab = HomeTab.games;
  static const String _tabKey = 'home_tab';

  /// The two-way switch's old setting, read once for players upgrading.
  static const String _oldTabKey = 'home_tab_stories';

  bool get _stories => _tab == HomeTab.mystery;
  bool get _cooking => _tab == HomeTab.cooking;
  bool get _friends => _tab == HomeTab.friends;

  /// Favourites and recently played games, saved on the device.
  GameShelf _shelf = GameShelf.empty();

  /// What's typed in the Games tab search box.
  final TextEditingController _search = TextEditingController();
  String get _query => _search.text.trim();

  @override
  void initState() {
    super.initState();
    _loadBests();
    _loadTab();
    _loadShelf();
  }

  Future<void> _loadShelf() async {
    final shelf = await GameShelf.load();
    if (mounted) setState(() => _shelf = shelf);
  }

  Future<void> _toggleFavourite(_Entry e) async {
    Sound.play(Sfx.pop, volume: 0.6);
    await _shelf.toggleFavourite(e.scoreKey);
    if (mounted) setState(() {});
  }

  /// The entries for [keys], skipping any game that no longer exists.
  List<_Entry> _entriesFor(List<String> keys) => [
    for (final k in keys) ..._allGames.where((e) => e.scoreKey == k),
  ];

  Future<void> _loadTab() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_tabKey);
      final tab = saved != null
          ? HomeTab.values.firstWhere((t) => t.name == saved, orElse: () => HomeTab.games)
          : (prefs.getBool(_oldTabKey) ?? false)
          ? HomeTab.mystery
          : HomeTab.games;
      if (mounted && tab != _tab) setState(() => _tab = tab);
    } catch (_) {
      // Keep the games tab.
    }
  }

  Future<void> _setTab(HomeTab tab) async {
    if (tab == _tab) return;
    Sound.play(switch (tab) {
      HomeTab.mystery => Sfx.creak,
      HomeTab.cooking => Sfx.pop,
      HomeTab.games => Sfx.select,
      HomeTab.friends => Sfx.cheer,
    }, volume: 0.6);
    setState(() => _tab = tab);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tabKey, tab.name);
    } catch (_) {
      // Not saved this time.
    }
  }

  Widget _tabSwitch() => Center(
    child: SegmentedButton<HomeTab>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.06),
        foregroundColor: Colors.white70,
        selectedBackgroundColor: switch (_tab) {
          HomeTab.mystery => const Color(0xFF8E1B1B),
          HomeTab.cooking => const Color(0xFFE8833A),
          HomeTab.games => const Color(0xFF5B4BD6),
          HomeTab.friends => const Color(0xFF00897B),
        },
        selectedForegroundColor: Colors.white,
        side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        visualDensity: VisualDensity.compact,
      ),
      segments: [
        for (final (tab, label, icon) in const [
          (HomeTab.games, 'Games', Icons.sports_esports),
          (HomeTab.mystery, 'Mystery', Icons.search),
          (HomeTab.cooking, 'Cooking', Icons.restaurant),
          (HomeTab.friends, 'Friends', Icons.groups),
        ])
          ButtonSegment(
            value: tab,
            label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
            // Only the chosen tab shows its icon, so four fit on a phone.
            icon: _tab == tab ? Icon(icon, size: 18) : null,
          ),
      ],
      selected: {_tab},
      onSelectionChanged: (s) => _setTab(s.first),
    ),
  );

  @override
  void dispose() {
    _intro.dispose();
    _search.dispose();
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
    Sound.play(Sfx.select);
    _shelf.played(entry.scoreKey);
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
    if (mounted) setState(() {});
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
    final content = SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  const Align(alignment: Alignment.centerRight, child: SoundButton(background: Color(0x22FFFFFF))),
                  _staggered(0, _header(played)),
                  const SizedBox(height: 18),
                  _tabSwitch(),
                  const SizedBox(height: 24),
                  if (_stories)
                    StoriesHome()
                  else if (_cooking)
                    const RecipeBook()
                  else if (_friends)
                    ..._friendSections()
                  else ...[
                    _searchBox(),
                    if (_query.isNotEmpty) ..._searchResults() else ...[..._shelfRows(), ..._sections()],
                  ],
                ],
              ),
            ),
          ),
        );
    return Scaffold(
      // The mysteries sit on a detective's desk; the games keep the night sky.
      body: _stories
          ? DeskBackground(child: content)
          : _cooking
          ? Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF6B4226), Color(0xFF4A2D18), Color(0xFF2E1B0E)],
                ),
              ),
              child: content,
            )
          : Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1B1C3A), Color(0xFF14152B), Color(0xFF0E0F20)],
                ),
              ),
              child: content,
            ),
    );
  }

  Widget _card(_Entry e) => _GameCard(
    entry: e,
    best: _bests[e.scoreKey] ?? 0,
    favourite: _shelf.isFavourite(e.scoreKey),
    onTap: () => _open(e),
    onFavourite: () => _toggleFavourite(e),
  );

  Widget _searchBox() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(
      controller: _search,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(color: Colors.white),
      cursorColor: Colors.white,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search ${_allGames.length} games',
        hintStyle: const TextStyle(color: Colors.white54),
        prefixIcon: const Icon(Icons.search, color: Colors.white70),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close, color: Colors.white70),
                onPressed: () => setState(_search.clear),
              ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.08),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(40), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(40),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
        ),
      ),
    ),
  );

  /// Every game whose title or description matches the search, in one grid.
  List<Widget> _searchResults() {
    final found = [
      for (final e in _allGames)
        if (GameShelf.matches(_query, e.title, e.subtitle)) e,
    ];
    if (found.isEmpty) {
      return [
        const SizedBox(height: 40),
        const Icon(Icons.search_off_rounded, size: 48, color: Colors.white38),
        const SizedBox(height: 8),
        Text(
          'No games match "$_query"',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
      ];
    }
    return [
      const SizedBox(height: 8),
      Text(found.length == 1 ? '1 game found' : '${found.length} games found', style: const TextStyle(color: Colors.white70, fontSize: 14)),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        children: [for (final e in found) _card(e)],
      ),
    ];
  }

  /// Favourites and recently played, each a sideways row of small cards,
  /// with the same gap below them as before every other section.
  List<Widget> _shelfRows() {
    final rows = _shelfRowWidgets();
    return rows.isEmpty ? rows : [...rows, const SizedBox(height: 26)];
  }

  List<Widget> _shelfRowWidgets() => [
    for (final (title, icon, keys) in [
      ('Favourites', Icons.favorite_rounded, _shelf.favourites),
      ('Recently played', Icons.history_rounded, _shelf.recent),
    ])
      if (_entriesFor(keys) case final entries when entries.isNotEmpty) ...[
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(icon, size: 18, color: Colors.white70),
            const SizedBox(width: 6),
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(width: 140, child: _card(entries[i])),
          ),
        ),
      ],
  ];

  /// Every group of games: an optional heading, then a two-column grid of
  /// square cards so plenty fit on screen at once.
  List<Widget> _sections() => _gameGrids(
    const [
      (null, null),
      ('Permainan Malaysia', 'Traditional games and kampung favourites'),
      ('Board & Puzzle Classics', 'Favourites played all over the world'),
      ('Last Card Variations', 'Same cards, wilder rules'),
      ('Brain Puzzles', 'Think, draw, solve'),
    ],
    [_games, _malaysianGames, _classicGames, _lastCardVariants, _brainPuzzles],
  );

  List<Widget> _friendSections() => _gameGrids(
    const [
      ('Pass the phone', 'For 2 to 8 friends taking turns on one phone'),
      ('Face to face', 'Two players, one phone between you'),
    ],
    [_passPhoneGames, _faceToFaceGames],
  );

  /// Titled grids of game cards, one per group.
  List<Widget> _gameGrids(List<(String?, String?)> groups, List<List<_Entry>> lists) {
    var n = 1;
    final out = <Widget>[];
    for (var g = 0; g < groups.length; g++) {
      final (title, subtitle) = groups[g];
      if (title != null) {
        out
          ..add(const SizedBox(height: 26))
          ..add(_staggered(n++, _SectionHeader(title: title, subtitle: subtitle!)))
          ..add(const SizedBox(height: 14));
      }
      out.add(
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          children: [for (final e in lists[g]) _staggered(n++, _card(e))],
        ),
      );
    }
    return out;
  }

  Widget _header(int played) {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (r) => LinearGradient(colors: switch (_tab) {
            HomeTab.mystery => const [Color(0xFFFFFFFF), Color(0xFFE05A47)],
            HomeTab.cooking => const [Color(0xFFFFFFFF), Color(0xFFFFC97A)],
            HomeTab.games => const [Color(0xFFFFFFFF), Color(0xFFC9B8FF)],
            HomeTab.friends => const [Color(0xFFFFFFFF), Color(0xFF8FE3CF)],
          }).createShader(r),
          child: Text(
            switch (_tab) {
              HomeTab.mystery => 'Mystery Stories',
              HomeTab.cooking => 'Cooking Stories',
              HomeTab.games => 'Mini Games',
              HomeTab.friends => 'Play Together',
            },
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -0.5),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          switch (_tab) {
            HomeTab.mystery => 'Scary cases to solve',
            HomeTab.cooking => 'Cosy recipes from Nenek’s kitchen',
            HomeTab.games => '${_allGames.length} games · pick one',
            HomeTab.friends => 'Grab your friends, one phone is enough',
          },
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
        if (played > 0 && _tab == HomeTab.games) ...[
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
                  Flexible(
                    child: Text(
                      'Best scores in $played of ${_allGames.length} games',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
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
  const _GameCard({required this.entry, required this.best, required this.favourite, required this.onTap, required this.onFavourite});

  final _Entry entry;
  final int best;
  final bool favourite;
  final VoidCallback onTap;
  final VoidCallback onFavourite;

  @override
  State<_GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<_GameCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    return AnimatedScale(
      scale: _down ? 0.96 : 1,
      duration: const Duration(milliseconds: 120),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: e.colors.first.withValues(alpha: 0.28), blurRadius: 16, offset: const Offset(0, 5))],
        ),
        child: Material(
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (v) => setState(() => _down = v),
            child: Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: e.colors),
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  // Small tiles drop the description to keep the title readable.
                  final roomy = box.maxHeight >= 165;
                  return Stack(
                    children: [
                      // A big faded copy of the icon as a backdrop.
                      Positioned(
                        right: -16,
                        bottom: -18,
                        child: Icon(e.icon, size: box.maxWidth * 0.62, color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                                  ),
                                  child: Icon(e.icon, size: 26, color: Colors.white),
                                ),
                                const Spacer(),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    _FavouriteButton(on: widget.favourite, onTap: widget.onFavourite),
                                    if (widget.best > 0) ...[
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.25),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.emoji_events_rounded, size: 12, color: Color(0xFFFFE08A)),
                                            const SizedBox(width: 3),
                                            Text(
                                              '${widget.best}',
                                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              e.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w900, height: 1.15),
                            ),
                            if (roomy) ...[
                              const SizedBox(height: 4),
                              Text(
                                e.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 11.5, height: 1.25),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The heart on a game card. Tapping it saves the game to Favourites
/// without opening it.
class _FavouriteButton extends StatelessWidget {
  const _FavouriteButton({required this.on, required this.onTap});

  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: on ? 'Remove from favourites' : 'Add to favourites',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.22), shape: BoxShape.circle),
          child: Icon(on ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 17, color: on ? const Color(0xFFFF6B8A) : Colors.white),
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
                // Long values (like a long word) shrink instead of wrapping.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, maxLines: 1, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                ),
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
