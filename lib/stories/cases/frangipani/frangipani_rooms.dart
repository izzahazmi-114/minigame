import 'dart:ui';

import '../../engine/case_data.dart';

/// Villa Kemboja, room by room. Areas are in the 420×760 room world,
/// centred on (0, 0), and match the drawings in frangipani_art.dart.

const RoomExit _toFoyer = RoomExit(toRoom: 'foyer', area: Rect.fromLTWH(-60, 285, 120, 55), label: 'Foyer');

const Room foyer = Room(
  id: 'foyer',
  name: 'The Foyer',
  art: 'foyer',
  hotspots: [
    Hotspot(id: 'clock', area: Rect.fromLTWH(-175, -210, 44, 170), text: 'The grandfather clock ticks too loudly in the dark. Mak Som says the lights died at 11:40, just as it chimed the three-quarter.'),
    Hotspot(id: 'estate_photo', area: Rect.fromLTWH(-20, -200, 70, 54), text: 'A faded photo of the estate: endless rows of rubber trees, and the old banyan by the house, already huge.'),
    Hotspot(id: 'umbrellas', area: Rect.fromLTWH(-125, 150, 36, 60), text: 'An umbrella stand. Five umbrellas, all dry. Nobody went out tonight… or nobody admits it.'),
  ],
  exits: [
    RoomExit(toRoom: 'dining', area: Rect.fromLTWH(-205, -90, 36, 200), label: 'Dining room'),
    RoomExit(toRoom: 'garden', area: Rect.fromLTWH(-60, -40, 120, 160), label: 'Garden'),
    RoomExit(toRoom: 'kitchen', area: Rect.fromLTWH(-205, 285, 110, 55), label: 'Kitchen'),
    RoomExit(toRoom: 'guest_wing', area: Rect.fromLTWH(-60, 285, 120, 55), label: 'Guest wing'),
    RoomExit(toRoom: 'drawing_room', area: Rect.fromLTWH(95, 285, 110, 55), label: 'Drawing room'),
    RoomExit(toRoom: 'bedroom', area: Rect.fromLTWH(150, -325, 60, 60), label: 'Master bedroom'),
    RoomExit(toRoom: 'study', area: Rect.fromLTWH(60, -250, 70, 50), label: 'Study'),
  ],
);

const Room dining = Room(
  id: 'dining',
  name: 'The Dining Room',
  art: 'dining',
  hotspots: [
    Hotspot(id: 'table', area: Rect.fromLTWH(-170, 130, 340, 110), text: 'Dinner was left half eaten. Rendang, nasi minyak, five glasses. One chair pushed back hard: Adam left in a temper.'),
    Hotspot(id: 'sideboard', area: Rect.fromLTWH(-190, -20, 120, 90), text: "A crystal decanter, and Dr. Lim's reading glasses, folded neatly beside it."),
    Hotspot(id: 'harun_chair', area: Rect.fromLTWH(150, 120, 40, 160), text: "Tan Sri's high-backed chair. A folded napkin on it, embroidered with frangipani flowers."),
    Hotspot(id: 'dining_window', area: Rect.fromLTWH(-150, -280, 110, 150), text: 'Rain hammers the glass. Out in the dark, the banyan tree moves like something breathing.'),
  ],
  exits: [RoomExit(toRoom: 'foyer', area: Rect.fromLTWH(160, -100, 50, 120), label: 'Foyer')],
);

const Room kitchen = Room(
  id: 'kitchen',
  name: 'The Kitchen',
  art: 'kitchen',
  hotspots: [
    Hotspot(id: 'jar_pandan', area: Rect.fromLTWH(-170, -215, 56, 64), text: 'PANDAN. Bright green leaves. Sweet, grassy smell.'),
    Hotspot(id: 'jar_ginger', area: Rect.fromLTWH(-75, -215, 56, 64), text: 'HALIA (ginger). Pale yellow fibres. A hot, sharp smell.'),
    Hotspot(id: 'jar_honey', area: Rect.fromLTWH(20, -215, 56, 64), text: 'MADU (honey). Golden and sticky. Very sweet.'),
    Hotspot(id: 'jar_sugar', area: Rect.fromLTWH(115, -215, 56, 64), text: 'GULA (sugar). White grains. Sweet, and it dissolves completely in hot water.'),
    Hotspot(id: 'stove', area: Rect.fromLTWH(-190, 150, 170, 120), text: "The stove is cold. Mak Som made Tan Sri's drink here at ten o'clock, as she has every night for forty years."),
    Hotspot(
      id: 'drink_tray',
      area: Rect.fromLTWH(40, 140, 140, 80),
      text: "Mak Som's tray: the pot, a strainer and the recipe card. Compare it with what was in Tan Sri's cup.",
      puzzleId: 'p3_drink',
      requires: 'e_drink_cup',
      lockedText: "Mak Som's tray: the pot, a strainer and a cloth. Nothing seems wrong… yet.",
    ),
  ],
  exits: [
    RoomExit(toRoom: 'fuse_room', area: Rect.fromLTWH(150, -110, 60, 200), label: 'Fuse cupboard'),
    _toFoyer,
  ],
);

const Room fuseRoom = Room(
  id: 'fuse_room',
  name: 'The Fuse Cupboard',
  art: 'fuse_room',
  darkness: 0.97,
  hotspots: [
    Hotspot(id: 'fusebox', area: Rect.fromLTWH(-80, -200, 160, 220), text: 'The main fuse board. Every switch is down. Someone pushed the main fuse back in, but nothing lights up.', puzzleId: 'p1_fuse'),
    Hotspot(id: 'fuse_shelf', area: Rect.fromLTWH(110, -140, 90, 40), text: 'A dusty shelf with a clean, round mark in the dust, as if something was put down here in a hurry, and picked up again.'),
    Hotspot(id: 'bucket', area: Rect.fromLTWH(-190, 200, 50, 70), text: 'A mop and bucket. The mop is damp, but the floor is bone dry.'),
  ],
  exits: [RoomExit(toRoom: 'kitchen', area: Rect.fromLTWH(140, 190, 70, 130), label: 'Kitchen')],
);

const Room bedroom = Room(
  id: 'bedroom',
  name: "Tan Sri's Bedroom",
  art: 'bedroom',
  hotspots: [
    Hotspot(id: 'bed', area: Rect.fromLTWH(-180, 50, 230, 180), text: 'Tan Sri Harun lies under the sheet. You make yourself look closer, every detail, one by one.', puzzleId: 'p2_scene'),
    Hotspot(id: 'wardrobe', area: Rect.fromLTWH(-200, -230, 80, 230), text: 'Pressed shirts and a faint smell of camphor. Nothing disturbed.'),
  ],
  exits: [_toFoyer],
);

/// The bedroom again, for the close search of the crime scene.
const Room bedroomScene = Room(
  id: 'bedroom_scene',
  name: "Tan Sri's Bedroom",
  art: 'bedroom',
  hotspots: [
    Hotspot(id: 'petals', area: Rect.fromLTWH(90, 280, 110, 40), text: 'Frangipani petals by the window, still fresh. But no frangipani grows on this side of the house.'),
    Hotspot(id: 'pillow', area: Rect.fromLTWH(-175, 55, 70, 40), text: 'Long black hairs on the pillow. Too straight, all exactly the same length. Like hair from a wig, not a woman.'),
    Hotspot(id: 'neck', area: Rect.fromLTWH(-150, 92, 150, 76), text: 'Scratches on his neck, like claw marks. But there is no blood at all. They were made after his heart had stopped.'),
    Hotspot(id: 'cup', area: Rect.fromLTWH(86, 30, 30, 34), text: 'His nightly herbal drink, half finished. Under the pandan there is a bitter smell.'),
    Hotspot(id: 'window_sill', area: Rect.fromLTWH(50, -132, 140, 30), text: 'The window is wide open and the sill is soaked. Yet there is no mud on the floor inside. Nobody climbed in.'),
    Hotspot(id: 'bed_clock', area: Rect.fromLTWH(118, 32, 28, 28), text: 'The bedside clock stopped at 11:52, its glass cracked, as if knocked over in a struggle.'),
    Hotspot(id: 'slippers', area: Rect.fromLTWH(-60, 250, 60, 30), text: 'His slippers, side by side, exactly where he left them.'),
    Hotspot(id: 'wardrobe_scene', area: Rect.fromLTWH(-200, -230, 80, 230), text: 'Pressed shirts. Nothing disturbed.'),
  ],
);

const Room study = Room(
  id: 'study',
  name: 'The Study',
  art: 'study',
  hotspots: [
    Hotspot(id: 'portrait_father', area: Rect.fromLTWH(-180, -280, 90, 110), text: 'A stern portrait. The brass plate reads: "Haji Malik bin Osman, 1902 – 1961." Harun always called him Ayah.'),
    Hotspot(id: 'wedding_photo', area: Rect.fromLTWH(-50, -260, 80, 64), text: 'A wedding photo: Harun and Rohana, 1984. He looks happier than you have ever seen him.'),
    Hotspot(id: 'study_mirror', area: Rect.fromLTWH(110, -290, 80, 200), text: 'The tall mirror. Your torch flares in the old glass. For a moment the room behind you looks… crowded.'),
    Hotspot(
      id: 'desk_safe',
      area: Rect.fromLTWH(110, 140, 80, 90),
      text: "A small iron safe with four brass wheels. A note in Harun's hand is taped to it: \"Ayah's last year, then the year I married. The last two numbers of each.\"",
      puzzleId: 'p4_safe',
    ),
    Hotspot(
      id: 'diary',
      area: Rect.fromLTWH(-130, 66, 50, 30),
      text: 'Harun\'s diary. The last pages are written in a strange code. In the margin: "Shift by the number in our motto."',
      puzzleId: 'p5_cipher',
      requires: 'e_diary',
      lockedText: 'A red leather blotter, clean and empty. Harun kept the things that mattered locked away.',
    ),
    Hotspot(id: 'bookshelf', area: Rect.fromLTWH(-205, -100, 60, 200), text: 'Estate ledgers, year by year. In the land-title files, every page from 1985 onwards is missing.'),
    Hotspot(id: 'motto', area: Rect.fromLTWH(-30, -130, 120, 26), text: 'Carved above the door: "TIGA PERKARA: Setia. Jujur. Berani." Three things: loyal, honest, brave.'),
  ],
  exits: [RoomExit(toRoom: 'foyer', area: Rect.fromLTWH(-20, -90, 100, 200), label: 'Foyer')],
);

const Room drawingRoom = Room(
  id: 'drawing_room',
  name: 'The Drawing Room',
  art: 'drawing_room',
  hotspots: [
    Hotspot(
      id: 'statements',
      area: Rect.fromLTWH(-200, 185, 400, 110),
      text: 'Five of them sit in a half circle, watching you. Their stories are in your notebook. Time to work out who was where at 11:45.',
      puzzleId: 'p6_timeline',
    ),
    Hotspot(
      id: 'key_log',
      area: Rect.fromLTWH(-90, -84, 180, 26),
      text: 'On the mantelpiece: the estate key log, in Farid\'s neat hand. Two entries in October: "Title office opened for Dr. L." Both signed F.',
      evidenceId: 'e_key_log',
    ),
    Hotspot(
      id: 'fireplace',
      area: Rect.fromLTWH(-60, 10, 120, 110),
      text: 'In the ashes: scraps of a letter that did not quite burn. You lift them out, one by one.',
      puzzleId: 'p10_letter',
      requires: 'p9_laugh',
      lockedText: 'The fire has burned low. Something papery curls in the grate, but the coals are still too hot to touch.',
    ),
    Hotspot(id: 'drawing_window', area: Rect.fromLTWH(120, -280, 80, 150), text: 'From here you can see the banyan. Its hanging roots sway, though there is no wind.'),
  ],
  exits: [_toFoyer],
);

const Room garden = Room(
  id: 'garden',
  name: 'The Garden',
  art: 'garden',
  darkness: 0.97,
  hotspots: [
    Hotspot(id: 'mud_prints', area: Rect.fromLTWH(-50, 110, 100, 130), text: 'The wet path is full of footprints. Three different trails cross here. Kneel down and compare them with everyone\'s shoes.', puzzleId: 'p8_prints'),
    Hotspot(id: 'banyan', area: Rect.fromLTWH(50, -200, 90, 280), text: 'The great banyan. Mak Som says she lives here. The laugh comes from somewhere above you.', puzzleId: 'p9_laugh'),
    Hotspot(id: 'gate', area: Rect.fromLTWH(-200, 200, 90, 90), text: 'The garden gate. Two kinds of cigarette butts in the mud. Adam met someone here last night.'),
    Hotspot(id: 'frangipani_tree', area: Rect.fromLTWH(-200, -20, 80, 80), text: 'A small frangipani tree by the gate, the only one in the garden. One branch has been stripped of its flowers.'),
    Hotspot(
      id: 'branches',
      area: Rect.fromLTWH(30, -340, 160, 130),
      text: 'Up in the branches: a white dress and a long black wig, hung on a string pulley. A cord runs from it back towards the house.',
      evidenceId: 'e_wig_pulley',
      requires: 'p9_laugh',
      lockedText: 'The branches are too high and too dark to see into.',
    ),
  ],
  exits: [RoomExit(toRoom: 'foyer', area: Rect.fromLTWH(-60, 285, 120, 55), label: 'Back to the house')],
);

const Room guestWing = Room(
  id: 'guest_wing',
  name: 'The Guest Wing',
  art: 'guest_wing',
  darkness: 0.97,
  hotspots: [
    Hotspot(id: 'light_switch', area: Rect.fromLTWH(-160, -60, 26, 36), text: 'You flick the light switch. Nothing. The bulb is dead… or someone took it.', scareId: 's4_whisper'),
    Hotspot(
      id: 'prescription',
      area: Rect.fromLTWH(-100, -62, 50, 26),
      text: 'Dr. Lim\'s prescription pad. Printed at the top: "Dr. Lim Wei Ming, MMC Reg. No. 40726." His handwriting is spiky, all sharp angles.',
      evidenceId: 'e_prescription_pad',
    ),
    Hotspot(
      id: 'desk_papers',
      area: Rect.fromLTWH(-40, -40, 70, 70),
      text: 'A copy of the land papers, signed "H. Malik". Why would Dr. Lim keep these?',
      puzzleId: 'p11_signature',
      requires: 'e_prescription_pad',
      lockedText: 'A folder of papers. You would need some of Dr. Lim\'s handwriting to compare.',
    ),
    Hotspot(
      id: 'doctor_bag',
      area: Rect.fromLTWH(-150, 200, 90, 60),
      text: 'Dr. Lim\'s black bag, locked with three brass wheels. Doctors set them to numbers they never forget.',
      puzzleId: 'p12_bag',
      requires: 'e_prescription_pad',
      lockedText: 'Dr. Lim\'s black bag, locked with three brass wheels.',
    ),
    Hotspot(id: 'lim_shoes', area: Rect.fromLTWH(-34, 246, 82, 26), text: 'Black leather shoes by the door, freshly polished. The welts are still damp, and one heel has a little repair nail.'),
    Hotspot(id: 'guest_bed', area: Rect.fromLTWH(50, 70, 140, 120), text: 'The bed is made with hospital corners. Too neat for a man who "slept through everything".'),
  ],
  exits: [_toFoyer],
);

const List<Room> frangipaniRooms = [foyer, dining, kitchen, fuseRoom, bedroom, bedroomScene, study, drawingRoom, garden, guestWing];
