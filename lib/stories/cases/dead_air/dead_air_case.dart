import 'dart:ui';

import '../../../services/sound.dart' show Sfx;
import '../../engine/case_data.dart';
import '../../engine/phone_data.dart';
import 'dead_air_art.dart';
import 'dead_air_phone.dart';
import 'dead_air_puzzles.dart';
import 'dead_air_rooms.dart';
import 'dead_air_script.dart';

const String _onAir = 'studio_on_air';

/// Case 5: Dead Air. Rina Halim hosts the midnight show on a small PJ radio
/// station. At 2:10 am a regular caller whispers "he's here" on air, and by
/// morning she is dead.
StoryCase buildDeadAirCase() {
  registerDeadAirArt();
  return StoryCase(
    id: 'dead_air',
    coverRoom: 'studio_on_air',
    coverColor: const Color(0xFFD8B8E4),
    accent: const Color(0xFFE0B24A),
    title: 'Dead Air',
    tagline: 'At 2:10 am a regular caller whispered "he\'s here" on your show, and the line went dead. You heard it live. You\'re sure it was real.',
    contentWarning: 'Contains a murder, stalking, and sudden shocks.',
    shockLabel: 'Sudden shocks',
    accuseQuestion: 'Who killed Kak Liza?',
    accuseSlotTitles: const {
      AccuseSlot.motive: 'Why did he do it?',
      AccuseSlot.means: 'How was the call made?',
      AccuseSlot.opportunity: 'When did she really die?',
      AccuseSlot.ghost: 'Why does the call lie?',
    },
    accuseSlotPrompts: const {
      AccuseSlot.motive: 'Why did he kill Kak Liza?',
      AccuseSlot.means: 'How did her call reach your show?',
      AccuseSlot.opportunity: 'When did she really die, and where was he?',
      AccuseSlot.ghost: 'What gives the call away?',
    },
    silencedLine: 'Talk to my lawyer, Rina.',
    notebookOngoing: 'The show goes on tonight.',
    ambience: Sfx.city,
    extraSpeakers: const {
      'rina': ('Rina', Color(0xFFE8B4C8)),
      'kavitha': ('Inspector Kavitha', Color(0xFF6A8AB8)),
      'liza': ('Kak Liza', Color(0xFFD9A070)),
      'mat': ('Pak Mat', Color(0xFFA8B890)),
      'caller': ('Caller', Color(0xFFB8B8B8)),
    },
    suspects: const [
      Suspect(id: 'jai', name: 'Jai', role: 'Your producer, 38', profile: 'Faizal Jamal, across the glass in the booth every night for three years. Funny, kind, brings you teh tarik at a quarter to twelve.', color: Color(0xFF8FB8A0)),
      Suspect(id: 'shahrul', name: 'Shahrul Azmi', role: 'Kak Liza\'s ex-husband, 44', profile: 'Has been turning up at her door for months. Was hammering on it the Friday before she died.', color: Color(0xFF9A8A8A)),
      Suspect(id: 'aina', name: 'Aina Kamal', role: 'Kak Liza\'s sister, 24', profile: 'A nurse at Ampang Hospital. Fought with Kak Liza about money on the day she died.', color: Color(0xFFC8A0D8)),
      Suspect(id: 'hasnah', name: 'Puan Hasnah', role: 'Station manager, 52', profile: 'Runs Gelombang 89.1. Thinks the call was a ratings stunt, and the ratings have never been better.', color: Color(0xFFB8A070)),
    ],
    evidence: const [
      // Chapter 1.
      Evidence(id: 'e_show_live', name: 'On air', description: 'Mic, phone line and jingle up, talkback down. Lepak Tengah Malam, live at midnight.', kind: EvidenceKind.fact),
      Evidence(id: 'e_teh_tarik', name: 'Jai\'s teh tarik', description: 'On your desk every night at a quarter to twelve, kurang manis, without asking.', about: ['jai']),
      Evidence(id: 'e_contest_board', name: 'The contest board', description: '"THIS WEEK\'S PRIZE: RM 500! Call in Friday after 1 am." In Jai\'s handwriting.', about: ['jai']),
      // Chapter 2.
      Evidence(id: 'e_call_tagged', name: 'The call, tagged', description: '41 seconds. Rain from the start; "Rina… he\'s here" at 0:06; a two-note chime at 0:12 and a train at 0:14; banging on a door at 0:22; the line drops at 0:41.', kind: EvidenceKind.fact),
      Evidence(id: 'e_concert_trains', name: 'The late trains', description: 'Uncle Rahman\'s note on Jai\'s call sheet: the LRT ran till 2 am last Friday, for a concert. The only late night in a month.', kind: EvidenceKind.fact),
      Evidence(id: 'e_shahrul_record', name: 'Shahrul\'s record', description: 'Two police reports this year. Neighbours heard him hammering on her door the Friday before. No alibi after midnight.', kind: EvidenceKind.fact, about: ['shahrul']),
      Evidence(id: 'e_requests_book', name: 'Her requests notebook', description: 'Two years of song requests, a date by each. Some pages are in a code: rows of letters that don\'t make words.', about: ['aina']),
      Evidence(id: 'e_accounts_gap', name: 'The missing page', description: 'Her station accounts folder, with the contest payouts page torn out.'),
      Evidence(id: 'e_door_chain', name: 'The door chain', description: 'Unbroken. She opened the door to whoever came on Friday night.', kind: EvidenceKind.fact),
      Evidence(id: 'e_spare_key', name: 'The spare key', description: 'Taped under her shoe rack, for Aina.', about: ['aina']),
      Evidence(id: 'e_dry_laundry', name: 'The dry laundry', description: 'Pegged out on Friday, bone dry on Saturday. It didn\'t rain on her balcony on Friday night.', kind: EvidenceKind.fact),
      // Chapter 3.
      Evidence(id: 'e_rosli_winners', name: 'The Rosli winners', description: 'Every cash prize this year went to somebody called Rosli: Nor in February, Ahmad in May, Siti in August.', kind: EvidenceKind.fact),
      Evidence(id: 'e_contest_fraud', name: 'The contest fraud', description: 'A year of RM 500 prizes, all paid into the same two accounts of one family, the Roslis. Kak Liza found it.', kind: EvidenceKind.fact),
      Evidence(id: 'e_aina_alibi', name: 'Aina\'s roster', description: 'Ward 6B, Ampang Hospital, Friday 9 pm to Saturday 7 am. On the ward cameras all night.', kind: EvidenceKind.fact, about: ['aina']),
      // Chapter 4.
      Evidence(id: 'e_last_train', name: 'The last train', description: 'Taman Paramount\'s platform board: last train 11:58 pm, first train 6:00 am. Nothing at 2:10.', kind: EvidenceKind.fact),
      Evidence(id: 'e_dry_night', name: 'The weather record', description: 'MetMalaysia: no rain in PJ all this Friday night. The Friday before, it poured from 1 till 3 am.', kind: EvidenceKind.fact),
      Evidence(id: 'e_neighbour_statement', name: 'Mak Cik Salbiah', description: 'Her neighbour slept through this Friday: "So quiet." The Friday before, a man was banging on Kak Liza\'s door.', kind: EvidenceKind.fact, about: ['shahrul']),
      Evidence(id: 'e_another_night', name: 'The call is from another night', description: 'Trains, rain and the banging: none of it happened at 2:10 this Friday. All of it happened the Friday before.', kind: EvidenceKind.fact),
      Evidence(id: 'e_code_message', name: 'Her last request', description: 'In the sisters\' code, for this Friday\'s show: "Ask Rina about the contests."', kind: EvidenceKind.fact),
      Evidence(id: 'e_depot_tip', name: 'The depot board', description: 'From a listener at the LRT depot: concert service till 2 am last Friday, last train 11:58 pm this Friday.', kind: EvidenceKind.fact),
      // Chapter 5.
      Evidence(id: 'e_screened_call', name: 'The screened call', description: 'Last Friday, 1:52 am: Kak Liza on the screening line, 3 min 41 s, never aired. Its file was deleted from the logger on Saturday by user JAI.', kind: EvidenceKind.fact, about: ['jai']),
      Evidence(id: 'e_recordings_match', name: 'The recordings match', description: 'The screened call and the call you heard line up sound for sound until 0:41. Then the screened one keeps going: Jai\'s voice. "Kak Liza, breathe. I\'m here."', kind: EvidenceKind.fact, about: ['jai']),
      Evidence(id: 'e_raya_card', name: 'The Rosli Raya card', description: 'On Jai\'s shelf: a Raya card from "Mak Long and all the Rosli family", signed by Ahmad, Nor and Siti, the contest winners.', about: ['jai']),
      Evidence(id: 'l_jai_arrival', name: 'Jai\'s arrival', description: 'Jai told the police he was in the edit suite from 10:30. Pak Mat\'s book has him signing in at 11:38 pm.', kind: EvidenceKind.lie, about: ['jai']),
      Evidence(id: 'e_liza_phone', name: 'Kak Liza\'s phone', description: 'Hidden on the station roof. A 41-second call to the request line at 2:10 am Friday, exactly as long as the call you heard. And Monday\'s "stop".', about: ['jai']),
      Evidence(id: 'e_stop_text', name: '"stop"', description: 'A message from Kak Liza\'s number, sent during Monday\'s show. Somebody has her phone.', kind: EvidenceKind.fact),
    ],
    rooms: deadAirRooms,
    puzzles: deadAirPuzzles,
    phone: deadAirPhone,
    scares: const {
      's1_stop': ScareSpec(id: 's1_stop', kind: ScareKind.phoneBuzz, quietText: 'Your phone buzzes. A message from Kak Liza\'s number: "stop".'),
      's2_footsteps': ScareSpec(id: 's2_footsteps', kind: ScareKind.footsteps, quietText: 'Footsteps on the stairwell. Then Pak Mat\'s torch, and his cough.'),
      's3_lights': ScareSpec(id: 's3_lights', kind: ScareKind.lightsOut, quietText: 'The hut\'s one bulb dies. Your phone torch finds a plastic bag behind the transmitter.'),
    },
    chapters: [
      Chapter(
        id: 'da1',
        title: 'On Air',
        timeLabel: 'Friday, 11:45 pm · On air',
        recap: 'At 2:10 am Kak Liza called the show and whispered "Rina… he\'s here." Then the line went dead. By morning she was dead too.',
        steps: [
          DialogueStep(daCh1Open, backdropRoom: 'studio'),
          ExploreStep(rooms: ['studio', 'booth'], startRoom: 'studio', goals: {'p1_board', 'e_teh_tarik', 'e_contest_board'}, objective: 'Get ready for the show'),
          ChoiceStep(daCh1Live, backdropRoom: _onAir, options: daCh1Callers),
          DialogueStep(daCh1Late, backdropRoom: _onAir),
          DialogueStep(daCh1Call, backdropRoom: _onAir),
          DialogueStep(daCh1Dawn, backdropRoom: 'studio'),
        ],
      ),
      Chapter(
        id: 'da2',
        title: 'The Prank',
        timeLabel: 'Saturday · The morning after',
        recap: 'The police say the call fixes her death at 2:10, and they\'ve arrested her ex. But it didn\'t rain on her balcony that night, and her laundry is dry.',
        steps: [
          DialogueStep(daCh2Open, backdropRoom: 'studio'),
          ExploreStep(rooms: ['logger_room', 'station_corridor', 'studio', 'booth'], startRoom: 'logger_room', goals: {'p2_call', 'e_concert_trains'}, objective: 'Listen to the call again'),
          DialogueStep(daCh2Tagged, backdropRoom: 'logger_room'),
          DialogueStep(daCh2Flat, backdropRoom: 'liza_flat'),
          PuzzleStep('p3_flat'),
          ExploreStep(rooms: ['liza_flat', 'liza_balcony'], startRoom: 'liza_balcony', goals: {'e_dry_laundry'}, objective: 'Look at the balcony'),
          DialogueStep(daCh2Balcony, backdropRoom: 'liza_balcony'),
          ChoiceStep(daCh2Show, backdropRoom: _onAir, options: daCh2Choice),
        ],
      ),
      Chapter(
        id: 'da3',
        title: 'Kak Liza',
        timeLabel: 'Monday · Kak Liza',
        recap: 'Kak Liza found a year of contest prizes paid to one family, the Roslis. During your show, her phone sent you one word: "stop".',
        steps: [
          DialogueStep(daCh3Open, backdropRoom: 'station_office'),
          ExploreStep(rooms: ['station_office', 'station_corridor'], startRoom: 'station_office', goals: {'p4_winners', 'p5_payouts'}, objective: 'Go through the contest files'),
          DialogueStep(daCh3Fraud, backdropRoom: 'station_office'),
          DialogueStep(daCh3ShowOpen, backdropRoom: _onAir),
          ChoiceStep(daCh3Aina, backdropRoom: _onAir, options: daCh3AinaReplies),
          ScareStep('s1_stop'),
          DialogueStep(daCh3Stop, backdropRoom: _onAir),
          DialogueStep(daCh3Kavitha, backdropRoom: 'studio'),
          ChoiceStep(daCh3Show, backdropRoom: _onAir, options: daCh3Choice),
          DialogueStep(daCh3After, backdropRoom: 'studio'),
        ],
      ),
      Chapter(
        id: 'da4',
        title: 'The Last Train',
        timeLabel: 'Wednesday · The last train',
        recap: 'No trains, no rain and no banging at 2:10 that Friday. The call was real, but it was made the Friday before. Kak Liza wanted to ask you about the contests.',
        steps: [
          DialogueStep(daCh4Open, backdropRoom: 'liza_balcony'),
          ExploreStep(rooms: ['liza_balcony', 'liza_flat'], startRoom: 'liza_balcony', goals: {'e_last_train', 'e_neighbour_statement'}, objective: 'Check what the call says'),
          DialogueStep(daCh4Records, backdropRoom: 'liza_flat'),
          PuzzleStep('p6_what_call_says'),
          DialogueStep(daCh4Reveal, backdropRoom: 'liza_flat'),
          DialogueStep(daCh4Notebook, backdropRoom: 'liza_flat'),
          PuzzleStep('p7_requests'),
          DialogueStep(daCh4Code, backdropRoom: 'liza_flat'),
          ChoiceStep(daCh4Show, backdropRoom: _onAir, options: daCh4Choice),
        ],
      ),
      Chapter(
        id: 'da5',
        title: 'Screened',
        timeLabel: 'Thursday, 3:30 am · Screened',
        recap: 'Jai screened Kak Liza\'s call the Friday before and kept it. He signed in at 11:38, not 10:30. Her phone was on the station roof.',
        steps: [
          DialogueStep(daCh5Open, backdropRoom: 'logger_room'),
          ExploreStep(rooms: ['logger_room'], startRoom: 'logger_room', goals: {'p8_backup'}, objective: 'Search the backup'),
          DialogueStep(daCh5Screened, backdropRoom: 'logger_room'),
          PuzzleStep('p9_same_call'),
          DialogueStep(daCh5Voice, backdropRoom: 'logger_room'),
          ScareStep('s2_footsteps'),
          DialogueStep(daCh5Mat, backdropRoom: 'guard_desk'),
          ExploreStep(rooms: ['guard_desk', 'station_corridor', 'studio', 'booth'], startRoom: 'guard_desk', goals: {'p10_signed_in', 'e_raya_card'}, objective: 'Check Pak Mat\'s book, then the booth'),
          DialogueStep(daCh5Roof, backdropRoom: 'roof'),
          ExploreStep(rooms: ['roof', 'transmitter_hut'], startRoom: 'roof', goals: {'p11_phone'}, objective: 'Search the roof'),
          DialogueStep(daCh5Phone, backdropRoom: 'transmitter_hut'),
          ChoiceStep(daCh5Show, backdropRoom: 'studio', options: daCh5Choice),
        ],
      ),
      Chapter(
        id: 'da6',
        title: 'Dead Air',
        timeLabel: 'Friday, 11:45 pm · Dead air',
        recap: 'Live on air, with Jai across the glass, you told PJ who killed Kak Liza.',
        steps: [
          OnlyIf(Need(flags: {'jai_mic'}), DialogueStep(daCh6OpenJai, backdropRoom: _onAir)),
          OnlyIf(Need(flags: {'rina_mic'}), DialogueStep(daCh6OpenRina, backdropRoom: _onAir)),
          OnlyIf(Need(flags: {'air_jai_2', 'air_jai_3', 'air_jai_4'}), DialogueStep(daCh6AllWeek, backdropRoom: _onAir)),
          OnlyIf(Need(anyFlags: {'air_liza_2', 'air_liza_3', 'air_liza_4'}), DialogueStep(daCh6Listeners, backdropRoom: _onAir)),
          DialogueStep(daCh6Tell, backdropRoom: _onAir),
          ChoiceStep(daCh6Before, backdropRoom: _onAir, options: daCh6Last),
          AccuseStep(),
        ],
      ),
    ],
    accusation: const Accusation(
      killerId: 'jai',
      accepted: {
        AccuseSlot.motive: {'e_raya_card', 'e_contest_fraud'},
        AccuseSlot.means: {'e_screened_call', 'e_liza_phone', 'e_recordings_match'},
        AccuseSlot.opportunity: {'l_jai_arrival', 'e_another_night'},
        AccuseSlot.ghost: {'e_another_night', 'e_recordings_match'},
      },
      wrongSuspect: daWrong,
      weakEvidence: daWeak,
      confession: daConfessionRina,
      confessionIf: {'jai_mic': daConfessionJai, 'rina_mic': daConfessionRina},
      epilogue: daEpilogue,
      epilogueIf: {'air_liza': daEpilogueListeners, 'air_police': daEpiloguePolice},
      badEnding: daBadEnding,
      badEndingBack: 'Go back to the studio',
    ),
  );
}
