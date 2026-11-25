import 'dart:ui';

import '../../engine/case_data.dart';

/// The Bintang Timur Express, front to back: C (the dining car and its
/// pantry), A (first-class cabins), B (open berths) and D (the staff
/// compartment, then the luggage van). At night every carriage is searched
/// by torch, except the lit dining car, the pantry and the platform.

const Room aCorridor = Room(
  id: 'a_corridor',
  name: 'Carriage A corridor',
  art: 'nt_a_corridor',
  hotspots: [
    Hotspot(id: 'linen_cupboard', area: Rect.fromLTWH(-200, -150, 60, 140), text: 'The linen cupboard, door ajar. Stacks of folded sheets. From here you can see the doors of Cabins 6 and 7.'),
    Hotspot(id: 'cabin_doors', area: Rect.fromLTWH(20, -310, 140, 60), text: 'Cabin doors 3 to 8, brass numbers polished bright. A small keycard reader blinks green beside each one.'),
    Hotspot(
      id: 'roslan_corridor',
      area: Rect.fromLTWH(110, -40, 60, 170),
      text: 'Encik Roslan waits by the vestibule, hands folded. "Nobody\'s been in Cabin 6 tonight. The passenger never showed. I haven\'t set foot in it."',
      evidenceId: 'l_roslan_cabin6',
      requires: 'p5_cabin6',
      lockedText: 'Encik Roslan walks the corridor, calm, checking each door as he passes.',
    ),
    Hotspot(
      id: 'print_cards',
      area: Rect.fromLTWH(-90, 160, 90, 50),
      text: 'Five print cards, one for each of them, laid out on your case. Roslan went first, without being asked.',
      evidenceId: 'e_prints_taken',
      requires: 'p5_cabin6',
      lockedText: 'Your fingerprint kit, still zipped in its case.',
    ),
    Hotspot(
      id: 'door_log',
      area: Rect.fromLTWH(-190, 40, 90, 40),
      text: 'The conductor\'s printout: the keycard log for every Carriage A door tonight. Three entries don\'t fit.',
      puzzleId: 'p6_doorlog',
      requires: 'p5_cabin6',
      lockedText: 'A clipboard on the cupboard door. Tomorrow\'s linen order.',
    ),
  ],
  exits: [
    RoomExit(toRoom: 'dining_car', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Dining car'),
    RoomExit(toRoom: 'cabin_3', area: Rect.fromLTWH(-210, -230, 50, 60), label: 'Cabin 3'),
    RoomExit(toRoom: 'cabin_6', area: Rect.fromLTWH(160, -230, 50, 60), label: 'Cabin 6'),
    RoomExit(toRoom: 'cabin_7', area: Rect.fromLTWH(160, 150, 50, 60), label: 'Cabin 7'),
    RoomExit(toRoom: 'carriage_b', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Carriage B'),
  ],
);

const RoomExit _toCorridor = RoomExit(toRoom: 'a_corridor', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Corridor');

const Room cabin3 = Room(
  id: 'cabin_3',
  name: 'Cabin 3 (yours)',
  art: 'nt_cabin_3',
  hotspots: [
    Hotspot(id: 'cabin3_window', area: Rect.fromLTWH(-70, -310, 140, 90), text: 'Your window. Dark palms, a level crossing, its bell fading. Then black again.'),
    Hotspot(id: 'your_bag', area: Rect.fromLTWH(-180, 150, 100, 60), text: 'Your bag. A change of clothes, a paperback, and the fingerprint kit you never travel without.'),
    Hotspot(
      id: 'your_notebook',
      area: Rect.fromLTWH(40, 40, 100, 40),
      text: 'You write it down while it\'s fresh. STAFF-02 is Roslan\'s card. He says it went missing tonight, and that Nurul may have borrowed it.',
      evidenceId: 'l_roslan_card',
      requires: 'p6_doorlog',
      lockedText: 'Your notebook. Train times, and a list of things to do on holiday.',
    ),
  ],
  exits: [_toCorridor],
);

const Room cabin6 = Room(
  id: 'cabin_6',
  name: 'Cabin 6',
  art: 'nt_cabin_6',
  hotspots: [
    Hotspot(id: 'cabin6_search', area: Rect.fromLTWH(-120, -40, 240, 160), text: 'Cabin 6. Booked, paid for, and empty all night. Nurul unlocked it for you. Search every detail.', puzzleId: 'p5_cabin6'),
  ],
  exits: [_toCorridor],
);

/// Cabin 6 again, for the close search.
const Room cabin6Scene = Room(
  id: 'cabin_6_scene',
  name: 'Cabin 6',
  art: 'nt_cabin_6',
  hotspots: [
    Hotspot(id: 'bunk_made', area: Rect.fromLTWH(-130, 0, 170, 90), text: 'The bunk is made, the sheet tucked tight at the corners. Nobody has slept here.'),
    Hotspot(id: 'booking_card', area: Rect.fromLTWH(100, -210, 70, 40), text: 'A booking card in the door holder: "R. HASSAN · Cabin 6". Ticked "boarded" in the inspector\'s pen.'),
    Hotspot(id: 'boot_print', area: Rect.fromLTWH(-160, 200, 70, 40), text: 'A boot print on the floor by the connecting door. A heavy work boot, not a passenger\'s slipper.'),
    Hotspot(id: 'door_handle', area: Rect.fromLTWH(-200, -110, 40, 40), text: 'The Cabin 6 handle of the connecting door. A clear fingerprint on the brass. You lift it with your kit.'),
    Hotspot(id: 'brass_dust', area: Rect.fromLTWH(-200, -46, 40, 30), text: 'Fresh brass dust under the keyhole. A key was turned in this lock, and recently.'),
    Hotspot(id: 'water_bottle', area: Rect.fromLTWH(60, 130, 30, 44), text: 'A complimentary bottle of water. The seal is unbroken.'),
  ],
);

const Room cabin7 = Room(
  id: 'cabin_7',
  name: 'Cabin 7',
  art: 'nt_cabin_7',
  darkness: 0.9,
  hotspots: [
    Hotspot(id: 'cabin7_search', area: Rect.fromLTWH(-120, -40, 240, 160), text: 'The judge\'s cabin. The light is broken, so it\'s your torch or nothing. Search every detail.', puzzleId: 'p1_cabin7'),
    Hotspot(id: 'the_judge', area: Rect.fromLTWH(-100, -225, 200, 60), text: 'Datuk Rahim Othman, sixty-four, a retired judge. He lies in the lower bunk under a sheet, as if asleep.'),
    Hotspot(id: 'wife_photo', area: Rect.fromLTWH(120, -220, 60, 70), text: 'A framed photo of his late wife on the shelf. Written across one corner, in his hand: "Aminah, 14·08".'),
    Hotspot(
      id: 'briefcase',
      area: Rect.fromLTWH(-180, 170, 110, 60),
      text: 'His briefcase, under the bunk. A four-digit lock.',
      puzzleId: 'p2_briefcase',
      requires: 'p1_cabin7',
      lockedText: 'Something leather under the bunk. Search the cabin first.',
    ),
  ],
  exits: [_toCorridor],
);

/// Cabin 7 again, for the close search.
const Room cabin7Scene = Room(
  id: 'cabin_7_scene',
  name: 'Cabin 7',
  art: 'nt_cabin_7',
  darkness: 0.9,
  hotspots: [
    Hotspot(id: 'door_chain', area: Rect.fromLTWH(150, -130, 40, 80), text: 'The door chain, still fixed to the frame. Not broken, not cut. Nobody left by this door.'),
    Hotspot(id: 'tea_cup', area: Rect.fromLTWH(40, 60, 40, 30), text: 'The tea cup by the bunk. Cold now, with a bitter smell under the sugar.'),
    Hotspot(id: 'pill_bottle', area: Rect.fromLTWH(-40, 60, 30, 36), text: 'His own sleeping pills, his name on the label. The bottle is empty.'),
    Hotspot(id: 'connecting_door', area: Rect.fromLTWH(-205, -210, 55, 220), text: 'The connecting door to Cabin 6. Locked, with a staff-key keyhole. "Passengers can\'t open this. Staff can."'),
    Hotspot(id: 'latch_wool', area: Rect.fromLTWH(-128, -80, 24, 24), text: 'Caught on the connecting door\'s latch plate: a thread of navy wool.'),
    Hotspot(id: 'clipping', area: Rect.fromLTWH(60, 200, 80, 40), text: 'A newspaper clipping, folded small in his wallet. 2009: "Judge Rahim jails Rosli Hassan, 31, for armed robbery."'),
    Hotspot(id: 'cabin7_window', area: Rect.fromLTWH(-40, -330, 140, 90), text: 'The blind is down. Behind it, black fields and the odd kampung light.'),
    Hotspot(id: 'slippers', area: Rect.fromLTWH(110, 270, 60, 30), text: 'Hotel slippers, set side by side. He was a tidy man.'),
  ],
);

const Room carriageB = Room(
  id: 'carriage_b',
  name: 'Carriage B',
  art: 'nt_carriage_b',
  darkness: 0.9,
  hotspots: [
    Hotspot(id: 'berths', area: Rect.fromLTWH(40, -220, 160, 200), text: 'Two rows of berths behind green curtains. Snoring, a baby fussing, someone\'s radio turned very low.'),
    Hotspot(id: 'b10_neighbour', area: Rect.fromLTWH(-190, -260, 90, 80), text: 'The uncle in B10 pokes his head out. "That boy in B09? Snored right through the tunnel. Like a lorry."'),
    Hotspot(id: 'weijie_ticket', area: Rect.fromLTWH(-180, 0, 70, 40), text: 'Wei Jie\'s ticket, tucked into the curtain of his berth. Seat B09, and it was never punched.', evidenceId: 'e_ticket_b09'),
  ],
  exits: [
    RoomExit(toRoom: 'a_corridor', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Carriage A'),
    RoomExit(toRoom: 'staff_compartment', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Staff compartment'),
  ],
);

const Room diningCar = Room(
  id: 'dining_car',
  name: 'Dining car',
  art: 'nt_dining_car',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'passengers', area: Rect.fromLTWH(-100, -320, 200, 90), text: 'The five of them, at the dining tables. Their stories about the tunnel are in your notebook. Work out who was where from 11:15 to 11:21.', puzzleId: 'p3_tunnel'),
    Hotspot(id: 'salmah_stub', area: Rect.fromLTWH(-190, -140, 60, 30), text: 'Salmah\'s ticket stub, beside her teh tarik. Seat B14, stamped RWG: Rawang.', evidenceId: 'e_stub_b14'),
    Hotspot(id: 'roslan_log', area: Rect.fromLTWH(110, -80, 90, 50), text: 'Roslan\'s ticket-check log, open on the counter for you. Neat pencil, times and seat numbers. By his log, he was doing rounds in Carriage B all through the tunnel.', evidenceId: 'e_roslan_log'),
    Hotspot(id: 'ticket_punch', area: Rect.fromLTWH(130, 10, 60, 30), text: 'Roslan\'s ticket punch, on the counter. It stamps a three-letter station code. Ticket stamps show the station where the ticket was punched.', evidenceId: 'e_stamp_rule'),
    Hotspot(id: 'order_pad', area: Rect.fromLTWH(20, 90, 80, 40), text: 'Nurul\'s tea order pad. "10:50 Cabin 7: nephew in there, voices raised. Left tea at door." Below it: "Cup changed. RH said Datuk asked for his own mug."', evidenceId: 'e_order_pad'),
    Hotspot(id: 'victor_stub', area: Rect.fromLTWH(-190, 120, 60, 30), text: 'Victor\'s ticket stub, under his laptop. Cabin A5, stamped TJM: Tanjung Malim.', evidenceId: 'e_stub_a5'),
    Hotspot(id: 'victor_notebook', area: Rect.fromLTWH(-110, 200, 80, 40), text: 'Victor\'s notebook, left open by his cup: "Rahim — Rosli Hassan case 2009 — was the witness paid?"', evidenceId: 'e_victor_notebook'),
  ],
  exits: [
    RoomExit(toRoom: 'pantry', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Pantry'),
    RoomExit(toRoom: 'a_corridor', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Carriage A'),
  ],
);

const Room pantry = Room(
  id: 'pantry',
  name: 'Pantry',
  art: 'nt_pantry',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'tea_urn', area: Rect.fromLTWH(-60, -100, 120, 80), text: 'The tea urn, hissing quietly. A row of clean mugs hangs on hooks above it.'),
    Hotspot(id: 'half_teh', area: Rect.fromLTWH(90, 20, 70, 50), text: 'A teh tarik, half poured. The froth has gone flat. Two mugs set out side by side, as if for a talk.'),
    Hotspot(id: 'pantry_note', area: Rect.fromLTWH(-170, 40, 90, 40), text: 'Nurul\'s order pad, a line in her round hand: "Gone to the van for milk — N." The van is at the very back of the train.', evidenceId: 'e_pantry_note'),
    Hotspot(
      id: 'pantry_bin',
      area: Rect.fromLTWH(-150, 170, 90, 80),
      text: 'Torn pages in the bin, under the tea leaves. Thick cream paper, a judge\'s neat hand. Somebody tore up his diary.',
      puzzleId: 'p9_diary',
      requires: 'p8_nurul_phone',
      lockedText: 'The pantry bin. Tea leaves and sugar packets.',
    ),
  ],
  exits: [RoomExit(toRoom: 'dining_car', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Dining car')],
);

const Room staffCompartment = Room(
  id: 'staff_compartment',
  name: 'Staff compartment',
  art: 'nt_staff_compartment',
  hotspots: [
    Hotspot(id: 'staff_desk', area: Rect.fromLTWH(-170, -125, 180, 90), text: 'Roslan\'s desk: ticket pads, a thermos of kopi, and a staff radio on its charger.'),
    Hotspot(id: 'key_cabinet', area: Rect.fromLTWH(100, -230, 90, 120), text: 'The staff key cabinet, locked. A hook for every key, and a name under each hook.'),
    Hotspot(id: 'spare_jacket', area: Rect.fromLTWH(-190, -270, 70, 130), text: 'Roslan\'s spare jacket on its hook. Navy wool. The left cuff is torn, a few threads hanging loose. The same navy as the thread on the latch.', evidenceId: 'e_spare_jacket'),
    Hotspot(id: 'staff_drawer', area: Rect.fromLTWH(20, -40, 70, 36), text: 'His staff badge, face down in the drawer. You turn it over: "ROSLAN BIN HASSAN". Hassan. Like Rosli Hassan.', evidenceId: 'e_badge'),
    Hotspot(id: 'drawer_key', area: Rect.fromLTWH(110, -40, 60, 36), text: 'Under the badge, a brass master key on a pink lanyard. Nurul\'s. "It never leaves me, Inspector. Never."', evidenceId: 'e_master_key'),
    Hotspot(id: 'roslan_logbook', area: Rect.fromLTWH(-150, 80, 110, 50), text: 'His ticket-check log, and the line\'s timetable pinned above the desk. Check one against the other.', puzzleId: 'p10_timetable'),
    Hotspot(
      id: 'print_kit',
      area: Rect.fromLTWH(40, 120, 110, 50),
      text: 'Your print cards, beside the lift from the Cabin 6 handle. Compare them, one by one.',
      puzzleId: 'p11_door_print',
      requires: 'p10_timetable',
      lockedText: 'Your fingerprint kit. The log first.',
    ),
  ],
  exits: [
    RoomExit(toRoom: 'carriage_b', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Carriage B'),
    RoomExit(toRoom: 'luggage_van', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Luggage van'),
  ],
);

const Room luggageVan = Room(
  id: 'luggage_van',
  name: 'Luggage van',
  art: 'nt_luggage_van',
  darkness: 0.9,
  hotspots: [
    Hotspot(id: 'parcels', area: Rect.fromLTWH(-190, -120, 200, 160), text: 'Parcels stacked to the roof, and steel cages of post bags, strapped down for the night.'),
    Hotspot(
      id: 'guard_radio',
      area: Rect.fromLTWH(100, -260, 90, 60),
      text: 'The guard\'s radio. You key it, low: "Padang Besar, this is Inspector Tan. Have officers on the platform." A crackle, then: "Understood."',
      evidenceId: 'e_police_called',
      requires: 'p12_hide',
      lockedText: 'The guard\'s radio on its bracket, hissing softly.',
    ),
    Hotspot(id: 'van_cages', area: Rect.fromLTWH(50, 60, 140, 150), text: 'The post-bag cages along the right-hand wall, strapped down in rows. Search behind them by torchlight.', puzzleId: 'p7_van'),
    Hotspot(
      id: 'nurul_phone',
      area: Rect.fromLTWH(-170, 130, 90, 50),
      text: 'Nurul\'s phone, dropped behind a cage. The glass is cracked. A pattern lock, and her bracelet on the lock-screen photo.',
      puzzleId: 'p8_nurul_phone',
      requires: 'p7_van',
      lockedText: 'Behind the parcels, in the dark.',
    ),
  ],
  exits: [RoomExit(toRoom: 'staff_compartment', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Staff compartment')],
);

const Room platformPadangBesar = Room(id: 'platform_padang_besar', name: 'Padang Besar platform', art: 'nt_platform_padang_besar', searchTool: SearchTool.lens, darkness: 0);

const List<Room> nightTrainRooms = [aCorridor, cabin3, cabin6, cabin6Scene, cabin7, cabin7Scene, carriageB, diningCar, pantry, staffCompartment, luggageVan, platformPadangBesar];
