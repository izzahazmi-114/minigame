import 'package:flutter/painting.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/phone_data.dart';

/// A tiny case used by the engine tests. It exercises every kind of step,
/// a locked hotspot, a hotspot scare and a puzzle opened from a room.
StoryCase testCase() => StoryCase(
  id: 'test',
  title: 'The Test Case',
  tagline: 'A small mystery for tests.',
  suspects: const [
    Suspect(id: 'ali', name: 'Ali', role: 'Gardener', profile: 'Quiet.', color: Color(0xFF8BC34A)),
    Suspect(id: 'mei', name: 'Mei', role: 'Cook', profile: 'Busy.', color: Color(0xFFFF7043)),
  ],
  evidence: const [
    Evidence(id: 'e_key', name: 'Brass key', description: 'Found under the mat.'),
    Evidence(id: 'e_note', name: 'Note', description: 'It says: the cook did it.'),
    Evidence(id: 'e_knife', name: 'Kitchen knife', description: 'Missing from the block.'),
    Evidence(id: 'l_ali', name: "Ali's lie", description: 'He was not in the garden.', kind: EvidenceKind.lie),
  ],
  rooms: const [
    Room(
      id: 'hall',
      name: 'Hall',
      art: 'test_hall',
      hotspots: [
        Hotspot(id: 'mat', area: Rect.fromLTWH(-60, 100, 120, 40), text: 'A dusty mat. Something glints.', evidenceId: 'e_key'),
        Hotspot(id: 'drawer', area: Rect.fromLTWH(80, -40, 60, 40), text: 'The drawer opens. A note.', evidenceId: 'e_note', requires: 'e_key', lockedText: 'Locked.'),
        Hotspot(id: 'mirror', area: Rect.fromLTWH(-150, -200, 60, 90), text: 'Just your reflection… now.', scareId: 's_mirror'),
      ],
      exits: [RoomExit(toRoom: 'kitchen', area: Rect.fromLTWH(150, 0, 50, 120), label: 'Kitchen')],
    ),
    Room(
      id: 'kitchen',
      name: 'Kitchen',
      art: 'test_kitchen',
      hotspots: [Hotspot(id: 'block', area: Rect.fromLTWH(-40, 0, 80, 60), text: 'One knife is missing.', puzzleId: 'p_match')],
      exits: [RoomExit(toRoom: 'hall', area: Rect.fromLTWH(-200, 0, 50, 120), label: 'Hall')],
    ),
  ],
  puzzles: const {
    'p_match': PuzzleSpec(
      id: 'p_match',
      title: 'Which knife?',
      intro: 'Match the gap to a knife.',
      type: PuzzleType.match,
      config: null,
      hints: ['Look at the size.', 'It is the long one.', 'Pick the bread knife.'],
      rewards: ['e_knife'],
    ),
    'p_final': PuzzleSpec(
      id: 'p_final',
      title: 'The last lock',
      intro: 'Open it.',
      type: PuzzleType.codeLock,
      config: null,
      hints: ['One.', 'Two.', 'Three.'],
      rewards: ['l_ali'],
    ),
  },
  scares: const {
    's_mirror': ScareSpec(id: 's_mirror', kind: ScareKind.figure, quietText: 'For a moment, someone stood behind you.'),
    's_end': ScareSpec(id: 's_end', kind: ScareKind.face, quietText: 'A face at the window, then nothing.'),
  },
  chapters: const [
    Chapter(
      id: 'c1',
      title: 'The Hall',
      recap: 'You found a key, a note and a missing knife.',
      steps: [
        DialogueStep([Line('Rain hammers the roof.'), Line('Someone took the knife.', speaker: 'mei')], backdropRoom: 'hall'),
        ExploreStep(rooms: ['hall', 'kitchen'], startRoom: 'hall', goals: {'e_note', 'p_match'}, objective: 'Search the house'),
      ],
    ),
    Chapter(
      id: 'c2',
      title: 'The End',
      recap: 'You named the culprit.',
      steps: [PuzzleStep('p_final'), ScareStep('s_end'), AccuseStep()],
    ),
  ],
  accusation: const Accusation(
    killerId: 'mei',
    accepted: {
      AccuseSlot.motive: {'e_note'},
      AccuseSlot.means: {'e_knife'},
      AccuseSlot.opportunity: {'e_key'},
      AccuseSlot.ghost: {'l_ali'},
    },
    wrongSuspect: {
      'ali': [Line('It was not me!', speaker: 'ali')],
    },
    weakEvidence: [Line('That proves nothing.', speaker: 'mei')],
    confession: [Line('Fine. It was me.', speaker: 'mei')],
    epilogue: [Line('The rain stops.')],
  ),
);

/// The test case plus a small phone: a friendly contact, a suspect with one
/// good and three bad questions, a message, and a seized phone with a PIN.
StoryCase testPhoneCase() {
  final base = testCase();
  Evidence about(Evidence e, List<String> who) => Evidence(id: e.id, name: e.name, description: e.description, kind: e.kind, about: who);
  return base.copyWith(
    evidence: [
      for (final e in base.evidence)
        if (e.id == 'e_key' || e.id == 'e_note' || e.id == 'l_ali') about(e, ['ali']) else e,
    ],
    phone: const PhoneSetup(
      contacts: [
        Contact(id: 'pal', name: 'Pal', kind: ContactKind.friendly),
        Contact(id: 'ali', name: 'Ali', kind: ContactKind.suspect),
      ],
      questions: [
        ChatQuestion(id: 'q_good', contactId: 'ali', text: 'Where were you?', need: Need(done: {'e_key'}), reply: [Line('In the garden.', speaker: 'ali')], gives: ['l_ali']),
        ChatQuestion(id: 'q_bad1', contactId: 'ali', text: 'You did it!', bad: true, reply: [Line('How dare you.', speaker: 'ali')]),
        ChatQuestion(id: 'q_bad2', contactId: 'ali', text: 'Confess!', bad: true, reply: [Line('Stop it.', speaker: 'ali')]),
        ChatQuestion(id: 'q_bad3', contactId: 'ali', text: 'I know about the key.', need: Need(done: {'e_key'}), bad: true, reply: [Line('Enough.', speaker: 'ali')]),
        ChatQuestion(id: 'q_pal', contactId: 'pal', text: 'Silly question?', bad: true, reply: [Line('Ha. No.', speaker: 'pal')]),
      ],
      messages: [IncomingMessage(id: 'm_tip', contactId: 'pal', text: 'Check the drawer.', need: Need(done: {'e_key'}), attach: 'e_note')],
      phones: [
        SeizedPhone(
          id: 'ali_phone',
          owner: 'ali',
          title: "Ali's phone",
          pin: '1234',
          items: [
            PhoneItem(id: 'i_photo', app: PhoneApp.gallery, title: 'IMG_0042', body: 'A bread knife on the counter.', time: '23:10', evidenceId: 'e_knife'),
            PhoneItem(id: 'i_chat', app: PhoneApp.messages, title: 'Mum', body: 'Dinner at 8?', time: '18:02'),
          ],
        ),
      ],
    ),
  );
}

/// The test case with a decoy choice and then a path-deciding choice, both
/// with the same shape, before the final step.
StoryCase testBranchCase({List<ChoiceOption>? decoyOptions}) {
  final base = testCase();
  return base.copyWith(
    chapters: [
      Chapter(
        id: 'b1',
        title: 'The Fork',
        recap: 'You chose.',
        steps: [
          ChoiceStep(
            const [Line('Which way?', speaker: 'aziz')],
            options: decoyOptions ?? const [
              ChoiceOption('Left', flag: 'went_left', reply: [Line('Left it is.', speaker: 'aziz')]),
              ChoiceOption('Right', flag: 'went_right', reply: [Line('Right, then.', speaker: 'aziz')]),
            ],
          ),
          const ChoiceStep(
            [Line('Trust her?', speaker: 'aziz')],
            decidesPath: true,
            replayLabel: 'Trust Mei',
            options: [
              ChoiceOption('Yes', flag: 'trusted', reply: [Line('Then we trust.', speaker: 'aziz')]),
              ChoiceOption('No', flag: 'doubted', reply: [Line('Then we doubt.', speaker: 'aziz')]),
            ],
          ),
          ExploreStep(rooms: ['hall', 'kitchen'], startRoom: 'hall', goals: {'e_note', 'p_match'}),
          PuzzleStep('p_final'),
          AccuseStep(),
        ],
      ),
    ],
  );
}
