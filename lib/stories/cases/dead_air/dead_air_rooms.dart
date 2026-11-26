import 'dart:ui';

import '../../engine/case_data.dart';
import '../../engine/phone_data.dart';

/// Gelombang 89.1 FM, third floor, Section 13, PJ, and Kak Liza's flat in
/// SS2. The station corridor joins the studio (and its booth), the logger
/// room, the office, the guard desk and the stairs to the roof, where the
/// transmitter hut is. The roof and the hut are searched by torch at night;
/// everywhere else is lit.

const Need _fromCh2 = Need(chapter: 1);
const Need _fromCh4 = Need(chapter: 3);
const Need _fromCh5 = Need(chapter: 4);

const RoomExit _toCorridor = RoomExit(toRoom: 'station_corridor', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Corridor');

const Room studio = Room(
  id: 'studio',
  name: 'Studio 1',
  art: 'da_studio',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'desk', area: Rect.fromLTWH(-190, 20, 380, 110), text: 'The mixing desk, cold. Mic, the phone line, the jingle: they come up in that order or the whole of PJ hears a squeal.', puzzleId: 'p1_board'),
    Hotspot(id: 'teh_tarik', area: Rect.fromLTWH(120, -30, 60, 50), text: 'A teh tarik in a plastic bag with a straw, kurang manis, on your side of the desk. Jai brings one every night at a quarter to twelve, without asking.', evidenceId: 'e_teh_tarik'),
    Hotspot(id: 'mic', area: Rect.fromLTWH(-60, -150, 120, 130), text: 'Your mic on its arm, with the foam cover Kak Liza sent you for your birthday. It has "RINA" stitched on it, a bit crooked.'),
    Hotspot(id: 'on_air', area: Rect.fromLTWH(-40, -330, 80, 50), text: 'The red ON AIR light over the door. Three years of nights under it.'),
    Hotspot(id: 'booth_glass', area: Rect.fromLTWH(30, -290, 170, 140), text: 'The glass to the producer\'s booth. Jai waves, headphones round his neck.'),
  ],
  exits: [
    RoomExit(toRoom: 'booth', area: Rect.fromLTWH(160, -120, 50, 70), label: 'Booth'),
    _toCorridor,
  ],
);

const Room booth = Room(
  id: 'booth',
  name: 'The producer\'s booth',
  art: 'da_booth',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'call_screen', area: Rect.fromLTWH(-180, -120, 200, 110), text: 'The call screen. Every call comes here first. Jai screens them, and puts the good ones through to you.'),
    Hotspot(id: 'contest_board', area: Rect.fromLTWH(40, -300, 150, 100), text: 'The contest board: "THIS WEEK\'S PRIZE: RM 500! Call in Friday after 1 am." In Jai\'s handwriting.', evidenceId: 'e_contest_board'),
    Hotspot(
      id: 'call_sheet',
      area: Rect.fromLTWH(30, 30, 150, 80),
      text: 'Jai\'s call sheet from Friday. Uncle Rahman the taxi driver, his note beside it: "busy LAST Fri, concert, LRT till 2am." Last Friday was the only late night in a month.',
      evidenceId: 'e_concert_trains',
      onlyIf: _fromCh2,
    ),
    Hotspot(
      id: 'raya_card',
      area: Rect.fromLTWH(40, -190, 150, 60),
      text: 'On Jai\'s shelf, a Hari Raya card: "Selamat Hari Raya, Jai! From Mak Long and all the Rosli family." Signed inside: Ahmad, Nor, Siti. The contest winners. His cousins.',
      evidenceId: 'e_raya_card',
      onlyIf: _fromCh5,
    ),
    Hotspot(id: 'talkback', area: Rect.fromLTWH(-180, 40, 160, 70), text: 'The talkback button. Press it and only the studio hears you, never the listeners.'),
  ],
  exits: [RoomExit(toRoom: 'studio', area: Rect.fromLTWH(-210, -120, 50, 70), label: 'Studio')],
);

const Room loggerRoom = Room(
  id: 'logger_room',
  name: 'The logger room',
  art: 'da_logger_room',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'logger_rack', area: Rect.fromLTWH(-180, -260, 200, 200), text: 'The logger. It records everything that comes into the building: every line, aired or not, kept for thirty days. Friday, 2:10 am, line one.', puzzleId: 'p2_call'),
    Hotspot(id: 'logger_screen', area: Rect.fromLTWH(40, -200, 150, 100), text: 'A login screen. Three users: RINA, JAI, HASNAH.'),
    Hotspot(id: 'backup_files', area: Rect.fromLTWH(-180, 40, 200, 80), text: 'You plug the old laptop into the mirror drive. Its list of files goes back further than the logger\'s.', puzzleId: 'p8_backup', onlyIf: _fromCh5),
    Hotspot(id: 'old_drive', area: Rect.fromLTWH(60, 40, 120, 80), text: 'An old grey backup drive on the floor, humming, with a label in marker: "SUNDAY MIRROR. DON\'T UNPLUG."'),
  ],
  exits: [_toCorridor],
);

const Room stationOffice = Room(
  id: 'station_office',
  name: 'The station office',
  art: 'da_station_office',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'contest_files', area: Rect.fromLTWH(-180, -60, 170, 90), text: 'Kak Liza\'s contest files: a year of winners, each with a prize and a date.', puzzleId: 'p4_winners'),
    Hotspot(id: 'payout_ledger', area: Rect.fromLTWH(20, -60, 170, 90), text: 'The payout ledger, every transfer in Kak Liza\'s neat hand.', puzzleId: 'p5_payouts', requires: 'p4_winners', lockedText: 'Work out who won what first.'),
    Hotspot(id: 'liza_mug', area: Rect.fromLTWH(-60, 80, 80, 60), text: 'Kak Liza\'s mug, "WORLD\'S OKAYEST AUNTY", with a dry teabag in it.'),
    Hotspot(id: 'hasnah_door', area: Rect.fromLTWH(60, -300, 130, 160), text: 'Puan Hasnah\'s office. A brochure on the chair: "Unity Media Group. Growing together."'),
  ],
  exits: [_toCorridor],
);

const Room stationCorridor = Room(
  id: 'station_corridor',
  name: 'Third floor',
  art: 'da_station_corridor',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'water_cooler', area: Rect.fromLTWH(-190, 0, 80, 150), text: 'The water cooler, glugging to itself. Somebody has stuck a sign on it: "NOT FOR TEH TARIK".'),
    Hotspot(id: 'gold_discs', area: Rect.fromLTWH(-140, -280, 80, 90), text: 'Framed photos: the station\'s twentieth birthday, a Raya open house, you and Jai with a giant cheque for a listener.'),
  ],
  exits: [
    RoomExit(toRoom: 'studio', area: Rect.fromLTWH(-210, -230, 50, 70), label: 'Studio 1'),
    RoomExit(toRoom: 'logger_room', area: Rect.fromLTWH(160, -230, 50, 70), label: 'Logger room'),
    RoomExit(toRoom: 'station_office', area: Rect.fromLTWH(160, 120, 50, 70), label: 'Office'),
    RoomExit(toRoom: 'roof', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Stairs to the roof'),
    RoomExit(toRoom: 'guard_desk', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Downstairs'),
  ],
);

const Room guardDesk = Room(
  id: 'guard_desk',
  name: 'The guard desk',
  art: 'da_guard_desk',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'visitors_book', area: Rect.fromLTWH(-180, -60, 200, 80), text: 'Pak Mat\'s visitors\' book, ruled in pencil. Everybody signs. Friday night is a page of keys and times.', puzzleId: 'p10_signed_in', onlyIf: _fromCh5),
    Hotspot(id: 'little_radio', area: Rect.fromLTWH(60, -60, 100, 60), text: 'Pak Mat\'s little radio, tuned to 89.1. "I never miss your show, Cik Rina. Not one."'),
  ],
  exits: [RoomExit(toRoom: 'station_corridor', area: Rect.fromLTWH(-60, -380, 120, 50), label: 'Upstairs')],
);

const Room lizaFlat = Room(
  id: 'liza_flat',
  name: 'Kak Liza\'s flat',
  art: 'da_liza_flat',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'kitchen_radio', area: Rect.fromLTWH(60, -260, 120, 70), text: 'A radio on the kitchen shelf, still tuned to 89.1.'),
    Hotspot(id: 'requests_book', area: Rect.fromLTWH(70, -170, 110, 60), text: 'Her requests notebook: two years of songs, a date beside each. Some pages are in a kind of code: rows of letters that don\'t make words.', evidenceId: 'e_requests_book'),
    Hotspot(id: 'accounts_folder', area: Rect.fromLTWH(-180, -40, 150, 70), text: 'The station\'s accounts folder. The tabs run January to October. The page for the contest payouts has been torn out.', evidenceId: 'e_accounts_gap'),
    Hotspot(id: 'spare_key', area: Rect.fromLTWH(-30, 150, 70, 50), text: 'Under the shoe rack, taped to the wood: the spare key she kept for Aina.', evidenceId: 'e_spare_key'),
    Hotspot(
      id: 'neighbour',
      area: Rect.fromLTWH(130, 40, 70, 110),
      text: 'Mak Cik Salbiah from next door has let herself in to see who\'s here, still in her telekung. "Friday? So quiet, I slept right through. Not like the Friday before, when that man was banging and banging."',
      evidenceId: 'e_neighbour_statement',
      onlyIf: _fromCh4,
    ),
    Hotspot(id: 'door_chain', area: Rect.fromLTWH(-200, -250, 70, 130), text: 'The front door. The chain isn\'t broken. Whoever came in on Friday, she opened the door to them.', evidenceId: 'e_door_chain'),
  ],
  exits: [RoomExit(toRoom: 'liza_balcony', area: Rect.fromLTWH(160, -120, 50, 70), label: 'Balcony')],
);

const Room lizaBalcony = Room(
  id: 'liza_balcony',
  name: 'Kak Liza\'s balcony',
  art: 'da_liza_balcony',
  searchTool: SearchTool.lens,
  darkness: 0,
  hotspots: [
    Hotspot(id: 'laundry_line', area: Rect.fromLTWH(-180, -300, 360, 120), text: 'Her laundry, pegged out on Friday and never brought in. Bone dry and stiff. If it had rained on Friday night, it would still be damp.', evidenceId: 'e_dry_laundry'),
    Hotspot(id: 'platform_board', area: Rect.fromLTWH(20, 220, 160, 70), text: 'From up here you can read the platform board: "LAST TRAIN 11:58 PM. FIRST TRAIN 6:00 AM."', evidenceId: 'e_last_train', onlyIf: _fromCh4),
    Hotspot(id: 'lrt_below', area: Rect.fromLTWH(-180, 40, 360, 160), text: 'Taman Paramount LRT station, right below. Every train that stops plays two soft notes on the platform.'),
  ],
  exits: [RoomExit(toRoom: 'liza_flat', area: Rect.fromLTWH(-210, -120, 50, 70), label: 'Inside')],
);

const Room roof = Room(
  id: 'roof',
  name: 'The roof',
  art: 'da_roof',
  hotspots: [
    Hotspot(id: 'skyline', area: Rect.fromLTWH(-180, -300, 360, 120), text: 'PJ at night, and the dark line of the LRT going off towards KL.'),
  ],
  exits: [
    RoomExit(toRoom: 'transmitter_hut', area: Rect.fromLTWH(160, -120, 50, 70), label: 'Transmitter hut'),
    RoomExit(toRoom: 'station_corridor', area: Rect.fromLTWH(-60, 300, 120, 55), label: 'Downstairs'),
  ],
);

const Room transmitterHut = Room(
  id: 'transmitter_hut',
  name: 'The transmitter hut',
  art: 'da_transmitter_hut',
  hotspots: [
    Hotspot(id: 'transmitter', area: Rect.fromLTWH(-120, -250, 240, 260), text: 'The transmitter, warm and humming. 89.1, going out over PJ.'),
    Hotspot(
      id: 'plastic_bag',
      area: Rect.fromLTWH(60, 40, 120, 70),
      text: 'Wedged behind the transmitter, a plastic bag knotted tight. Inside, a phone in a pink case with a sticker of Siti Nurhaliza. Kak Liza\'s.',
      scareId: 's3_lights',
      puzzleId: 'p11_phone',
      onlyIf: _fromCh5,
    ),
  ],
  exits: [RoomExit(toRoom: 'roof', area: Rect.fromLTWH(-210, -120, 50, 70), label: 'Roof')],
);

/// Backdrop only: the studio at night, ON AIR lit, Jai across the glass.
const Room studioOnAir = Room(id: 'studio_on_air', name: 'On air', art: 'da_studio_on_air', searchTool: SearchTool.lens, darkness: 0);

const List<Room> deadAirRooms = [studio, booth, loggerRoom, stationOffice, stationCorridor, guardDesk, lizaFlat, lizaBalcony, roof, transmitterHut, studioOnAir];
