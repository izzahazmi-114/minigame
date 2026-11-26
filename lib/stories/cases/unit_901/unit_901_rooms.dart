import 'dart:ui';

import '../../engine/case_data.dart';
import '../../engine/phone_data.dart';

/// Residensi Kenanga, Cheras, and the places around Anis's life. Floor 9's
/// corridor joins her flat, the laundry room, 9-02 and Kak Mira's 9-05; the
/// lift takes you downstairs to the guardhouse, which leads on to car park
/// B2 and the bin room. The dark places (9-02 with its power off, B2, the
/// bin room and Zafran's car) are searched by torch; everywhere else is lit.

const Need _fromCh2 = Need(chapter: 1);
const Need _fromCh3 = Need(chapter: 2);
const Need _fromCh4 = Need(chapter: 3);
const Need _fromCh6 = Need(chapter: 6);

/// Path A: at dinner you blamed Danish. Path B: you stood up for him.
const Need _pathA = Need(flags: {'blamed_danish'});
const Need _pathB = Need(flags: {'trusted_danish'});

const RoomExit _bottom = RoomExit(toRoom: 'corridor_9', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Corridor');

const Room office = Room(
  id: 'office',
  name: 'Meranti & Co.',
  art: 'u9_office',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'pitch_board', area: Rect.fromLTWH(-190, -280, 170, 110), text: 'The pitch board for Seri Damai Homes. Three brand values down one side, your three taglines down the other. Line them up for the client.', puzzleId: 'p1_pitch'),
    Hotspot(id: 'team_desks', area: Rect.fromLTWH(20, -280, 170, 100), text: 'The team\'s desks, pushed together. A balloon from the pitch is still tied to Farah\'s chair.'),
    Hotspot(id: 'kopi', area: Rect.fromLTWH(50, -60, 70, 60), text: 'A kopi peng on your desk, less sugar, from the stall downstairs. Exactly how you take it. You don\'t remember ever telling him.', evidenceId: 'e_kopi_order'),
    Hotspot(id: 'sticky_note', area: Rect.fromLTWH(-170, -40, 110, 60), text: 'A yellow sticky note on your screen, in Zafran\'s neat capitals: "PROUD OF YOU. NOW GO EAT SOMETHING. — Z"', evidenceId: 'e_sticky_note'),
    Hotspot(id: 'office_window', area: Rect.fromLTWH(0, -372, 190, 80), text: 'Bangsar South at dusk. The LRT slides past, full of people going home.'),
    Hotspot(
      id: 'zafran_hand',
      area: Rect.fromLTWH(60, 90, 110, 140),
      text: 'Zafran\'s right hand is wrapped in a fresh bandage. He sees you looking and laughs. "Cooking. I\'m hopeless. Don\'t worry about me."',
      evidenceId: 'e_bandaged_hand',
      onlyIf: _fromCh3,
    ),
    Hotspot(
      id: 'wifi_router',
      area: Rect.fromLTWH(-170, -150, 110, 70),
      text: 'The office router blinks in the comms cupboard. Farah from IT owes you a favour. She prints you Wednesday morning\'s log, and the front-door cards beside it.',
      puzzleId: 'p9a_wifi',
      onlyIf: _pathA,
    ),
  ],
);

const Room anisFlat = Room(
  id: 'anis_flat',
  name: 'Unit 9-01 (yours)',
  art: 'u9_anis_flat',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'sofa', area: Rect.fromLTWH(-180, 40, 200, 100), text: 'Your first sofa, bought with your first pay. You still can\'t quite believe the flat is yours.'),
    Hotspot(id: 'family_photo', area: Rect.fromLTWH(60, -260, 90, 80), text: 'Mum and Ayah outside the house in Kuala Kangsar, squinting into the sun.'),
    Hotspot(id: 'plant', area: Rect.fromLTWH(110, 60, 70, 110), text: 'A money plant in a jam jar, from Mum. "So the flat feels lived in."'),
    Hotspot(
      id: 'case_table',
      area: Rect.fromLTWH(-40, -110, 130, 70),
      text: 'Your table, covered in printouts: the stairwell log, the gate log, the dashcam stills, Danish\'s stream. And Zafran\'s statement to the police, line by line.',
      puzzleId: 'p13_zafran_night',
      requires: 'e_dashcam',
      lockedText: 'Your table, covered in printouts. Something is still missing: what happened in B2 that night.',
      onlyIf: _fromCh6,
    ),
    Hotspot(
      id: 'your_phone',
      area: Rect.fromLTWH(-160, -200, 90, 60),
      text: 'Your phone. The residents\' group has three hundred new messages. You scroll back to Friday night. 12:30 am, Uncle Teoh: "Anyone smell burning?"',
      evidenceId: 'e_burning_msg',
      onlyIf: _fromCh2,
    ),
  ],
  exits: [_bottom],
);

const Room corridor9 = Room(
  id: 'corridor_9',
  name: 'Floor 9 corridor',
  art: 'u9_corridor_9',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(
      id: 'noticeboard',
      area: Rect.fromLTWH(-200, -150, 100, 80),
      text: 'Uncle Teoh at the noticeboard, his book under his arm. "9-07? Encik Zafran. Moved in a month after you, same agent." He nods at 9-02. "That one lost his family. Poor man."',
      evidenceId: 'e_moved_in',
    ),
    Hotspot(id: 'parcel', area: Rect.fromLTWH(-75, -125, 70, 40), text: 'A parcel on your doormat, addressed to 9-02, H. Nizam. Your phone pings: "Delivered to 9-01, 7:15 pm."', evidenceId: 'e_parcel_note'),
    Hotspot(
      id: 'door_902',
      area: Rect.fromLTWH(80, -160, 80, 80),
      text: 'You knock on 9-02 and hold out his parcel. Hairul takes it without a word. Then: "The white Myvi in lot 117. Yours?" You say yes. He looks at you for a long moment, and shuts the door.',
      evidenceId: 'e_car_question',
      requires: 'e_parcel_note',
      lockedText: '9-02. The blinds are always down.',
    ),
    Hotspot(
      id: 'shoe_rack',
      area: Rect.fromLTWH(-80, -60, 100, 60),
      text: 'The shoe rack outside 9-03. Huge sneakers, flip-flops, and a gym bag with a grey hoodie stuffed in the top. Through the door, someone laughs into a headset.',
      evidenceId: 'e_shoe_rack',
    ),
    Hotspot(
      id: 'mira_rushing',
      area: Rect.fromLTWH(60, 20, 90, 110),
      text: 'Kak Mira, in her nurse\'s uniform, hurrying for the lift. "Aleya! Lock the door, sayang!" She squeezes your arm. "Anis! Eat properly, okay?"',
      evidenceId: 'e_mira_rushed',
    ),
    Hotspot(id: 'zafran_lift', area: Rect.fromLTWH(-70, 150, 120, 90), text: 'Zafran, with bags of groceries, by the lift lobby. "Neighbour and boss. Lucky you." He grins. "Eat something, okay?"'),
    Hotspot(
      id: 'teoh_notice',
      area: Rect.fromLTWH(-200, 40, 90, 70),
      text: 'A new notice: "RESIDENTS PLEASE REMAIN CALM. THE COMMITTEE IS HELPING THE POLICE. — T.B.H." Someone has written "9-01" under it, and someone else has scribbled it out.',
      evidenceId: 'e_teoh_notice',
      onlyIf: _fromCh2,
    ),
    Hotspot(
      id: 'aleya_door',
      area: Rect.fromLTWH(80, 220, 70, 70),
      text: 'Aleya peeks out of 9-05. You smile; she doesn\'t. "Your white jacket is gone," she whispers. "Good. That jacket is scary." The door shuts.',
      evidenceId: 'e_aleya_scared',
      onlyIf: _fromCh2,
    ),
    Hotspot(
      id: 'stream_poster',
      area: Rect.fromLTWH(60, -300, 90, 60),
      text: 'A poster taped to 9-03\'s door: "DANISH_PLAYS · LIVE · FRIDAYS 9 PM – 1 AM". Friday is stream night, and it runs till one.',
      evidenceId: 'e_stream_poster',
      onlyIf: _fromCh4,
    ),
    Hotspot(
      id: 'gym_bag_open',
      area: Rect.fromLTWH(-80, 40, 100, 60),
      text: 'Danish\'s gym bag, still on the open rack outside 9-03, unzipped. The grey hoodie that was always stuffed in the top is gone. Anyone walking down the corridor could have taken it.',
      evidenceId: 'e_bag_open',
      onlyIf: Need(chapter: 4, flags: {'blamed_danish'}),
    ),
  ],
  exits: [
    RoomExit(toRoom: 'laundry', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Laundry room'),
    RoomExit(toRoom: 'anis_flat', area: Rect.fromLTWH(-210, -230, 50, 60), label: 'Your flat'),
    RoomExit(toRoom: 'unit_902', area: Rect.fromLTWH(160, -230, 50, 60), label: '9-02'),
    RoomExit(toRoom: 'mira_flat', area: Rect.fromLTWH(160, 150, 50, 60), label: '9-05'),
    RoomExit(toRoom: 'guardhouse', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Downstairs'),
  ],
);

const Room laundry = Room(
  id: 'laundry',
  name: 'Laundry room',
  art: 'u9_laundry',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'rack', area: Rect.fromLTWH(-190, -250, 150, 170), text: 'The drying rack by the window. You peg out your work shirts, and your white cardigan, the soft one Mum gave you for your first job.', evidenceId: 'e_cardigan_hung'),
    Hotspot(id: 'shelf', area: Rect.fromLTWH(20, -250, 170, 60), text: 'The shelf above the machines. You take out your hair clip to wash your face at the sink, and leave it there, by somebody\'s fabric softener.', evidenceId: 'e_clip_left'),
    Hotspot(id: 'washers', area: Rect.fromLTWH(20, -150, 170, 130), text: 'Two coin washers and a dryer that eats twenty-sen coins. One of them is always "ROSAK".'),
    Hotspot(id: 'laundry_door', area: Rect.fromLTWH(-180, 120, 90, 120), text: 'The laundry door. It squeaks on its hinge, loud enough to wake half the corridor.'),
    Hotspot(
      id: 'property_slip',
      area: Rect.fromLTWH(-190, -40, 140, 60),
      text: 'Your washing is still on the rack, all but one thing. The white cardigan is gone. A police property slip is clipped in its place: "1 cardigan, white. Seized."',
      evidenceId: 'e_cardigan_taken',
      onlyIf: _fromCh2,
    ),
    Hotspot(
      id: 'empty_shelf',
      area: Rect.fromLTWH(40, 20, 150, 60),
      text: 'The end of the shelf where you left your hair clip on Friday. It isn\'t there. You know where it was found: on the floor, beside him.',
      evidenceId: 'e_clip_gone',
      onlyIf: _fromCh2,
    ),
  ],
  exits: [_bottom],
);

const Room unit902 = Room(
  id: 'unit_902',
  name: 'Unit 9-02',
  art: 'u9_unit_902',
  hotspots: [
    Hotspot(id: 'shrine', area: Rect.fromLTWH(-190, -270, 110, 100), text: 'A small family shrine. A woman and a little boy in school uniform, smiling. "Suraya & Iman. 2023." A dried jasmine garland.'),
    Hotspot(id: 'file_cover', area: Rect.fromLTWH(-40, -110, 110, 60), text: 'A cardboard file on the desk, "3 CARS" in marker. Pages 1 and 2 are gone. Only page 3 is left: a white Myvi, a man\'s name, and "abroad. NOT HIM."'),
    Hotspot(id: 'evidence_marker', area: Rect.fromLTWH(90, -110, 60, 60), text: 'A yellow police marker on the desk, where a page lay. The police took page 1. It names you.'),
    Hotspot(id: 'toolbox', area: Rect.fromLTWH(-190, 40, 120, 90), text: 'A red toolbox in the cupboard, still latched. The police never opened it. Every tool in its place, except one: the 17 mm slot is empty.'),
    Hotspot(id: 'receipt', area: Rect.fromLTWH(-40, 60, 80, 50), text: 'A hardware-shop receipt, folded in the toolbox lid: "Brake-bleed kit, RM 38." Dated last Thursday.'),
    Hotspot(id: 'laptop', area: Rect.fromLTWH(70, 30, 120, 80), text: 'His old laptop, still on battery. A scheduling app is open: dozens of messages queued, all to one number. Yours.'),
    Hotspot(id: 'kettle', area: Rect.fromLTWH(100, -270, 80, 70), text: 'A kettle and one mug. Just the one.'),
    Hotspot(id: 'blinds', area: Rect.fromLTWH(-60, -310, 140, 80), text: 'The blinds are down. Car-park lights come through the slats in thin bars.'),
  ],
  exits: [_bottom],
);

const Room basementB2 = Room(
  id: 'basement_b2',
  name: 'Car park B2',
  art: 'u9_basement_b2',
  hotspots: [
    Hotspot(id: 'fluid_puddle', area: Rect.fromLTWH(-170, 40, 120, 60), text: 'A dark puddle under your Myvi\'s front wheel. It smells sweet and oily. Brake fluid.'),
    Hotspot(id: 'brake_line', area: Rect.fromLTWH(-190, -60, 90, 60), text: 'Behind the front wheel: the brake line, cut most of the way through. A neat cut. It would hold for a day or two, then fail at speed.'),
    Hotspot(id: 'glove', area: Rect.fromLTWH(-60, 120, 70, 50), text: 'A grey work glove under the car. A man\'s, large. The same brand as the box of them in 9-02.'),
    Hotspot(id: 'dashcam', area: Rect.fromLTWH(80, -200, 90, 60), text: 'In the car parked opposite, a dashcam on the windscreen. Its little red light is blinking. Recording.'),
    Hotspot(id: 'tyre_marks', area: Rect.fromLTWH(60, 60, 130, 60), text: 'Fresh black tyre marks out of the bay opposite, as if someone drove away in a hurry.'),
    Hotspot(id: 'lot_sign', area: Rect.fromLTWH(-190, -250, 110, 50), text: '"LOT 117 · 9-01." Your name, on a strip of tape.'),
    Hotspot(id: 'pillar', area: Rect.fromLTWH(-20, -280, 60, 140), text: 'A concrete pillar. "B2 · MIND YOUR HEAD."'),
  ],
  exits: [
    RoomExit(toRoom: 'guardhouse', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Guardhouse'),
    RoomExit(toRoom: 'zafran_car', area: Rect.fromLTWH(160, -120, 50, 60), label: 'Zafran\'s car'),
  ],
);

const Room guardhouse = Room(
  id: 'guardhouse',
  name: 'Guardhouse',
  art: 'u9_guardhouse',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'cctv_screens', area: Rect.fromLTWH(-190, -280, 180, 100), text: 'The CCTV screens: the lifts, the lobby, the gate. No camera in the stairwell.'),
    Hotspot(id: 'stairwell_pc', area: Rect.fromLTWH(60, -280, 120, 90), text: 'An old beige PC in the corner, humming. A label: "CARD ACCESS · STAIRWELL". A sticky note: "Password: ask committee."'),
    Hotspot(
      id: 'gate_book',
      area: Rect.fromLTWH(-190, -60, 150, 60),
      text: 'The guardhouse book for last Friday night, residents signing in at the gate: "9-05 A. Salleh, in, 9:05 pm." Hours before a night shift would end.',
      evidenceId: 'e_mira_back_905',
      onlyIf: _fromCh4,
    ),
    Hotspot(
      id: 'teoh_glasses',
      area: Rect.fromLTWH(40, -60, 130, 60),
      text: 'Uncle Teoh\'s reading glasses on the desk, a magnifier clipped to one lens. Under them, a hospital letter: cataract surgery, both eyes, "as soon as possible".',
      evidenceId: 'e_teoh_glasses',
      onlyIf: _fromCh4,
    ),
    Hotspot(id: 'guard_kopi', area: Rect.fromLTWH(-60, 80, 120, 70), text: 'The guard\'s radio plays old P. Ramlee songs. A kopi in a plastic bag, the straw chewed flat.'),
    Hotspot(
      id: 'parcel_book',
      area: Rect.fromLTWH(20, 200, 120, 60),
      text: 'The parcel and visitor book, open on the counter. Uncle Teoh turns it round for you: Tuesday to Thursday, every courier and every guest.',
      puzzleId: 'p9b_courier',
      onlyIf: _pathB,
    ),
  ],
  exits: [
    RoomExit(toRoom: 'corridor_9', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Floor 9'),
    RoomExit(toRoom: 'basement_b2', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Car park B2'),
    RoomExit(toRoom: 'bin_room', area: Rect.fromLTWH(160, 150, 50, 60), label: 'Bin room'),
  ],
);

const Room miraFlat = Room(
  id: 'mira_flat',
  name: 'Unit 9-05',
  art: 'u9_mira_flat',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'fridge_drawings', area: Rect.fromLTWH(-190, -270, 130, 120), text: 'Aleya\'s crayon drawings all over the fridge: the lift, the guard, Uncle Teoh with his book. She draws everything she sees.'),
    Hotspot(id: 'uniforms', area: Rect.fromLTWH(60, -270, 110, 130), text: 'Two nurse\'s uniforms on hangers, pressed and ready.'),
    Hotspot(id: 'tea_tray', area: Rect.fromLTWH(-60, 60, 120, 60), text: 'A tray of teh tarik and kuih lapis. Kak Mira always has something for you.'),
    Hotspot(
      id: 'school_form',
      area: Rect.fromLTWH(-190, -110, 110, 70),
      text: 'Aleya\'s school-trip form, signed by her mother, "Fri, 11 pm". Aleya sees you reading it. "Mama was home," she says. "She signed it in bed."',
      evidenceId: 'e_school_form',
      onlyIf: _fromCh4,
    ),
  ],
  exits: [
    RoomExit(toRoom: 'mira_balcony', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Balcony'),
    _bottom,
  ],
);

const Room miraBalcony = Room(
  id: 'mira_balcony',
  name: 'Kak Mira\'s balcony',
  art: 'u9_mira_balcony',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'chilli_plants', area: Rect.fromLTWH(-190, 40, 130, 100), text: 'Chilli plants in old paint tins, and a view straight down onto the car park.'),
    Hotspot(
      id: 'scorched_tin',
      area: Rect.fromLTWH(-40, -100, 120, 70),
      text: 'Behind the chilli plants, a biscuit tin, black inside. Under the ash, one corner of paper that didn\'t burn, in Hairul\'s hand: "…WVR 42…"',
      evidenceId: 'e_burnt_page',
      onlyIf: _fromCh6,
    ),
    Hotspot(id: 'washing_line', area: Rect.fromLTWH(20, -240, 170, 80), text: 'A washing line: Aleya\'s school blouses, and a nurse\'s cardigan.'),
  ],
  exits: [RoomExit(toRoom: 'mira_flat', area: Rect.fromLTWH(-60, 300, 120, 55), label: '9-05')],
);

const Room binRoom = Room(
  id: 'bin_room',
  name: 'Bin room',
  art: 'u9_bin_room',
  hotspots: [
    Hotspot(id: 'bins', area: Rect.fromLTWH(-190, -120, 220, 140), text: 'Four big green bins, and the smell of a week of Malaysian heat.'),
    Hotspot(id: 'recycling', area: Rect.fromLTWH(60, 60, 120, 90), text: 'Flattened boxes for recycling, tied with raffia.'),
    Hotspot(id: 'bin_door', area: Rect.fromLTWH(-190, 120, 110, 100), text: 'The bin-room door has no lock and no camera. Anyone in the building can walk in at any hour.'),
    Hotspot(
      id: 'bin_marker',
      area: Rect.fromLTWH(40, -260, 150, 90),
      text: 'Police tape round the third bin. A forensic officer, packing up, lets you see the photos on her camera: the grey hoodie, turned out. The blood is smeared inside the cuff, wiped on, not spattered.',
      evidenceId: 'e_hoodie_planted',
      onlyIf: _pathA,
    ),
  ],
  exits: [RoomExit(toRoom: 'guardhouse', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Guardhouse')],
);

const Room zafranCar = Room(
  id: 'zafran_car',
  name: 'Zafran\'s car',
  art: 'u9_zafran_car',
  hotspots: [
    Hotspot(id: 'dashboard', area: Rect.fromLTWH(-160, -220, 320, 90), text: 'A clean, cool car. A Meranti & Co. lanyard hangs from the mirror.'),
    Hotspot(id: 'back_seat', area: Rect.fromLTWH(-150, 60, 300, 110), text: 'The back seat. A folded jacket and a box of your team\'s pitch brochures.'),
    Hotspot(
      id: 'glovebox_a',
      area: Rect.fromLTWH(40, -110, 120, 60),
      text: 'The glovebox: his charger, a tin of mints, the car\'s papers. The dashcam on the windscreen is still recording. You ease out its little memory card and take it to Danish in the stairwell.',
      evidenceId: 'e_dashcam',
      onlyIf: _pathA,
    ),
    Hotspot(
      id: 'laptop_bag',
      area: Rect.fromLTWH(-60, 200, 120, 60),
      text: 'His laptop bag on the passenger seat, a "ZI Ventures" sticker on the flap. The case notes he wants.',
      onlyIf: _pathB,
    ),
    Hotspot(
      id: 'glovebox_b',
      area: Rect.fromLTWH(-150, -110, 130, 60),
      text: 'The glovebox: his charger, and the dashcam\'s memory card in a little sleeve marked "FRI". Your hands are shaking. You slip it into your pocket. Danish can copy it tonight.',
      evidenceId: 'e_dashcam',
      onlyIf: _pathB,
    ),
  ],
  exits: [RoomExit(toRoom: 'basement_b2', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Car park B2')],
);

/// Backdrops only: the Bangsar restaurant for the dinner, and the police
/// station meeting room for the charge.
const Room restaurant = Room(id: 'restaurant', name: 'A restaurant in Bangsar', art: 'u9_restaurant', searchTool: SearchTool.lens, darkness: 0);
const Room meetingRoom = Room(id: 'meeting_room', name: 'Meeting room', art: 'u9_meeting_room', searchTool: SearchTool.lens, darkness: 0);

const List<Room> unit901Rooms = [office, anisFlat, corridor9, laundry, unit902, basementB2, guardhouse, miraFlat, miraBalcony, binRoom, zafranCar, restaurant, meetingRoom];
