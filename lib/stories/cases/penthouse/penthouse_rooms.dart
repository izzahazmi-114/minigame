import 'dart:ui';

import '../../engine/case_data.dart';

/// Menara Seri and beyond. Every room is searched with the magnifying
/// glass, except the KLIA gate (a backdrop only).

const RoomExit _toLiving = RoomExit(toRoom: 'living_room', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Living room');

const Room livingRoom = Room(
  id: 'living_room',
  name: 'The Penthouse',
  art: 'pf_living',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'party_table', area: Rect.fromLTWH(-60, 190, 120, 60), text: 'A cake shaped like the PayLah logo, one slice cut. Champagne going flat. The speech cards are still on the table: "Tonight we change how Malaysia pays."'),
    Hotspot(id: 'bar', area: Rect.fromLTWH(90, 30, 120, 120), text: 'The bar. A bucket of melted ice, five bottles, and a row of clean glasses. Somebody kept refilling the ice all night.'),
    Hotspot(
      id: 'faiz_tablet',
      area: Rect.fromLTWH(-196, 236, 52, 32),
      text: 'Faiz\'s security tablet, left by the door. Camera list: "30-C Corridor: OFF 23:45 – 00:10." Every other camera: ON.',
      evidenceId: 'e_camera_off',
      requires: 'p2_rail_print',
      lockedText: 'A security tablet. Faiz is still holding on to it.',
    ),
    Hotspot(
      id: 'ryan_sleeve',
      area: Rect.fromLTWH(35, 136, 40, 134),
      text: 'Ryan stands by the bar, very still. His left shirt cuff hangs open. One cufflink is missing, and it matches the one on the balcony.',
      evidenceId: 'e_ryan_cuff',
      requires: 'p2_rail_print',
      lockedText: 'Ryan Lee, by the bar, talking quietly on his phone.',
    ),
    Hotspot(
      id: 'guests',
      area: Rect.fromLTWH(-190, 100, 180, 90),
      text: 'The five of them, on and around the sofa. Their stories are in your notebook. Work out where each of them was at 11:58.',
      puzzleId: 'p3_timeline',
      requires: 'p2_rail_print',
      lockedText: 'The guests wait on the sofa, held by uniformed officers.',
    ),
  ],
  exits: [
    RoomExit(toRoom: 'balcony', area: Rect.fromLTWH(150, -200, 60, 260), label: 'Balcony'),
    RoomExit(toRoom: 'study', area: Rect.fromLTWH(-210, -160, 50, 240), label: 'Study'),
    RoomExit(toRoom: 'lift_lobby', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Lift lobby'),
  ],
);

const Room balcony = Room(
  id: 'balcony',
  name: 'The Balcony',
  art: 'pf_balcony',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'scene', area: Rect.fromLTWH(-120, -40, 240, 140), text: 'Police tape, the city thirty floors down. This is where Danial was last seen alive. Search every detail.', puzzleId: 'p1_balcony'),
    Hotspot(
      id: 'rail',
      area: Rect.fromLTWH(-200, 112, 400, 40),
      text: 'Dr. Wong\'s team lifted a clear print from the glass rail. Compare it with Danial\'s own prints.',
      puzzleId: 'p2_rail_print',
      requires: 'p1_balcony',
      lockedText: 'Forensics are still dusting the rail. Look around the balcony first.',
    ),
    Hotspot(id: 'view', area: Rect.fromLTWH(-150, -330, 300, 200), text: 'The Petronas Towers glitter in the distance. Danial hated heights, his sister says. He never stood near the edge.'),
  ],
  exits: [RoomExit(toRoom: 'living_room', area: Rect.fromLTWH(-210, 240, 90, 100), label: 'Living room')],
);

/// The balcony again, for the close search.
const Room balconyScene = Room(
  id: 'balcony_scene',
  name: 'The Balcony',
  art: 'pf_balcony',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'lipstick_glass', area: Rect.fromLTWH(112, 56, 26, 38), text: 'A wine glass with a ring of red lipstick. Sofia wears that shade.'),
    Hotspot(id: 'broken_phone', area: Rect.fromLTWH(-34, 248, 48, 28), text: 'Danial\'s phone, its screen shattered. It flew out of his hand, or was knocked out of it.'),
    Hotspot(id: 'rail_scuffs', area: Rect.fromLTWH(30, 106, 70, 18), text: 'Black scuff marks on the rail\'s top bar, as if heels kicked against it. You don\'t kick if you jump.'),
    Hotspot(id: 'rail_print', area: Rect.fromLTWH(-70, 120, 46, 34), text: 'A clear handprint on the inside of the glass, at waist height. Someone gripped the rail hard.'),
    Hotspot(id: 'lock_panel', area: Rect.fromLTWH(-210, -72, 32, 66), text: 'The balcony door\'s smart-lock panel. Its last entry: "LOCKED by app 23:58:20". Not by hand.'),
    Hotspot(id: 'cufflink', area: Rect.fromLTWH(-170, 212, 26, 22), text: 'Half under the planter: a silver cufflink, its clasp snapped. Expensive, and broken in a struggle.'),
    Hotspot(id: 'chairs', area: Rect.fromLTWH(-50, 10, 100, 60), text: 'Two lounge chairs, cushions neat. Nobody sat here tonight.'),
    Hotspot(id: 'ashtray', area: Rect.fromLTWH(138, 246, 34, 26), text: 'An ashtray with one cigarette, lipstick on the filter.'),
  ],
);

const Room study = Room(
  id: 'study',
  name: "Danial's Study",
  art: 'pf_study',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'danial_phone', area: Rect.fromLTWH(10, 36, 46, 30), text: 'Danial\'s phone in an evidence bag, screen cracked, locked with a pattern. There\'s a smudge on the glass.', puzzleId: 'p5_unlock'),
    Hotspot(id: 'shredder', area: Rect.fromLTWH(118, 124, 54, 78), text: 'The paper shredder\'s bin is half full. Someone shredded something tonight, in a hurry.', puzzleId: 'p6_shredder'),
    Hotspot(id: 'charger', area: Rect.fromLTWH(-84, 38, 44, 26), text: 'A phone charging dock, empty now. Priya says her phone was on it while she was at the bar.'),
    Hotspot(id: 'shelves', area: Rect.fromLTWH(-205, -200, 70, 240), text: 'Business books, and a framed ringgit note: "PayLah\'s first ringgit, 2019".'),
  ],
  exits: [
    RoomExit(toRoom: 'balcony', area: Rect.fromLTWH(150, -160, 60, 260), label: 'Balcony'),
    _toLiving,
  ],
);

const Room liftLobby = Room(
  id: 'lift_lobby',
  name: 'Lift Lobby, Floor 30',
  art: 'pf_lift',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'camera_30c', area: Rect.fromLTWH(146, -304, 50, 34), text: 'Camera 30-C points straight at the penthouse door. Its little red light is dark.'),
    Hotspot(id: 'lift_panel', area: Rect.fromLTWH(-34, -244, 68, 32), text: 'The floor display. Only one lift came up to 30 after 11:30, and it took Sofia down at 11:59.'),
  ],
  exits: [
    _toLiving,
    RoomExit(toRoom: 'security_office', area: Rect.fromLTWH(-210, -60, 50, 200), label: 'Security office'),
  ],
);

const Room securityOffice = Room(
  id: 'security_office',
  name: 'Security Office',
  art: 'pf_security',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'monitors', area: Rect.fromLTWH(-190, -280, 380, 206), text: 'The monitor wall and the building\'s logs: lifts, doors, cameras and the smart-home, all time-stamped.', puzzleId: 'p7_logs'),
    Hotspot(id: 'printout', area: Rect.fromLTWH(-162, 16, 94, 30), text: 'The printed security log from the front desk. And on the server, the raw backup. Compare them.', puzzleId: 'p8_edited'),
    Hotspot(id: 'faiz_badge', area: Rect.fromLTWH(30, 8, 120, 38), text: 'Faiz\'s staff badge on the desk: "FAIZ ISMAIL · Night Security · Staff No. 3071".'),
    Hotspot(id: 'desk_phone', area: Rect.fromLTWH(-60, 46, 80, 50), text: 'The desk phone. The last incoming call was at 23:44, from a withheld number. It lasted 40 seconds.'),
  ],
  exits: [RoomExit(toRoom: 'lift_lobby', area: Rect.fromLTWH(140, 160, 70, 160), label: 'Lift lobby')],
);

const Room basement = Room(
  id: 'basement',
  name: 'Basement Car Park',
  art: 'pf_basement',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'locker', area: Rect.fromLTWH(60, -160, 32, 180), text: 'Locker 4: "F. ISMAIL". A four-digit lock.', puzzleId: 'p9_locker'),
    Hotspot(id: 'wong_kit', area: Rect.fromLTWH(20, 160, 160, 80), text: 'Dr. Wong has set up on the bonnet of a patrol car: the print lifted from Priya\'s phone screen, and everyone\'s prints.', puzzleId: 'p10_phone_print'),
    Hotspot(id: 'kamal_car', area: Rect.fromLTWH(-190, 90, 220, 120), text: 'Encik Kamal sits in his black car with the engine running, staring at his phone. He won\'t get out. Message him.'),
  ],
  exits: [RoomExit(toRoom: 'lift_lobby', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Lift up')],
);

const Room incidentRoom = Room(
  id: 'incident_room',
  name: 'Police Incident Room',
  art: 'pf_incident',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'email_printout', area: Rect.fromLTWH(30, 118, 90, 30), text: 'A printout of an email from Lion Gate\'s registry agent. It\'s in a shift code.', puzzleId: 'p11_lion_gate'),
    Hotspot(
      id: 'board',
      area: Rect.fromLTWH(-190, -300, 380, 220),
      text: 'The evidence board, covered in photos and cards. Time to string it all together.',
      puzzleId: 'p12_board',
      requires: 'p11_lion_gate',
      lockedText: 'The board is half-built. You still don\'t know who owns Lion Gate.',
    ),
    Hotspot(id: 'launch_poster', area: Rect.fromLTWH(-130, 118, 80, 30), text: 'A PayLah launch poster from the office: "PAYLAH IS LIVE · 7 MARCH".'),
  ],
);

const Room kliaGate = Room(id: 'klia_gate', name: 'KLIA, Gate C17', art: 'pf_gate', darkness: 0);

const List<Room> penthouseRooms = [livingRoom, balcony, balconyScene, study, liftLobby, securityOffice, basement, incidentRoom, kliaGate];
