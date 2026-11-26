import '../../engine/case_data.dart';
import '../../engine/phone_data.dart';

/// Anis's own phone. Some replies are small clues, but none is the only way
/// to a goal. Danish's and Uncle Teoh's hard questions go away after the
/// dinner, once they're on your side.

const Set<String> _paths = {'blamed_danish', 'trusted_danish'};
const Need _ch2 = Need(chapter: 1);
const Need _ch2BeforeDinner = Need(chapter: 1, notFlags: _paths);
const Need _pathA5 = Need(chapter: 4, flags: {'blamed_danish'});
const Need _pathB5 = Need(chapter: 4, flags: {'trusted_danish'});

const List<Contact> _contacts = [
  Contact(id: 'mum', name: 'Mum', kind: ContactKind.friendly),
  Contact(id: 'zafran', name: 'Zafran', kind: ContactKind.friendly),
  Contact(id: 'tan', name: 'Inspector Tan', kind: ContactKind.friendly, appears: _ch2),
  Contact(id: 'danish', name: 'Danish (9-03)', kind: ContactKind.suspect, appears: _ch2),
  Contact(id: 'mira', name: 'Kak Mira (9-05)', kind: ContactKind.suspect, appears: _ch2),
  Contact(id: 'teoh', name: 'Uncle Teoh (9-06)', kind: ContactKind.suspect, appears: _ch2),
  Contact(id: 'residents', name: 'Residents 9th Floor', kind: ContactKind.threat),
];

const List<IncomingMessage> _messages = [
  IncomingMessage(id: 'm_mum_pitch', contactId: 'mum', text: 'Adik, good luck for the pitch! Mum made rendang, I\'m freezing some for you.'),
  IncomingMessage(id: 'm_res_lift', contactId: 'residents', text: 'Uncle Teoh: Reminder! Lift B service on Monday. Please use Lift A. Thank you. — Committee'),
  IncomingMessage(id: 'm_zaf_won', contactId: 'zafran', need: Need(done: {'p1_pitch'}), text: 'Told you. Proud of you. Kopi\'s on me all month.'),
  IncomingMessage(id: 'm_res_burning', contactId: 'residents', need: _ch2, text: 'Uncle Teoh (Sat, 12:30 am): Anyone smell burning?'),
  IncomingMessage(id: 'm_res_rumour', contactId: 'residents', need: _ch2, text: '9-11: The girl in 9-01?? Always so quiet. It\'s always the quiet ones.'),
  IncomingMessage(id: 'm_res_calm', contactId: 'residents', need: Need(done: {'e_teoh_notice'}), text: 'Uncle Teoh: Residents please remain calm. The committee is helping the police.'),
  IncomingMessage(id: 'm_mum_worry', contactId: 'mum', need: _ch2, text: 'Adik, why are you not answering? Ayah wants to drive down. Call me, please.'),
  IncomingMessage(id: 'm_tan_bail', contactId: 'tan', need: _ch2, text: 'This is my number. You are on police bail, Cik Anis. Do not leave the Klang Valley.'),
  IncomingMessage(id: 'm_zaf_check', contactId: 'zafran', need: Need(chapter: 2), text: 'Did you get home okay? Lock your door. I\'m just down the corridor.'),
  IncomingMessage(id: 'm_res_teoh', contactId: 'residents', need: Need(done: {'p7_teoh_book'}), text: 'Uncle Teoh: Nobody should judge 9-01 before the police do. Including me.'),
  IncomingMessage(id: 'm_zaf_dinner', contactId: 'zafran', need: Need(chapter: 3), text: 'Dinner tonight. No arguments. I\'ll drive.'),
  // Wednesday, between the dinner and Chapter 5, on both paths.
  IncomingMessage(
    id: 'm_dan_stream',
    contactId: 'danish',
    need: Need(chapter: 4),
    text: 'Got it back! Friday, all four hours. Don\'t watch the crying bit. But kak, listen at 11:44. Something through the wall.',
    attach: 'e_restored_stream',
  ),
  // Path A: Danish is arrested, then let go.
  IncomingMessage(id: 'm_res_danish', contactId: 'residents', need: _pathA5, text: '9-11: They took the boy from 9-03!! Headphones all night, never says hello. Always knew.'),
  IncomingMessage(id: 'm_zaf_danish', contactId: 'zafran', need: _pathA5, text: 'Heard about Danish. I\'m so sorry, Anis. You were right about him. It\'s nearly over.'),
  IncomingMessage(id: 'm_dan_free', contactId: 'danish', need: Need(chapter: 6, flags: {'blamed_danish'}), text: 'They let me go. My mum cried the whole way to Seremban. Back Saturday.'),
  // Path B: a famous lawyer, for free.
  IncomingMessage(id: 'm_zaf_lawyer', contactId: 'zafran', need: _pathB5, text: 'You got Rajan Pillai?! That\'s incredible, Anis. The best in KL. Told you it would be okay.'),
  IncomingMessage(id: 'm_res_lawyer', contactId: 'residents', need: _pathB5, text: '9-11: The girl in 9-01 has a big-shot lawyer now. Where does a junior get that kind of money??'),
  // Chapter 6, both paths.
  IncomingMessage(
    id: 'm_mum_wedding',
    contactId: 'mum',
    need: Need(done: {'p11_three_cars'}),
    text: 'Found this tidying your old room. 15 Feb 2023, Kak Long\'s wedding! Look how pretty you were. Three days of rendang.',
    attach: 'e_anis_alibi',
  ),
  IncomingMessage(id: 'm_tan_monday', contactId: 'tan', need: Need(chapter: 6), text: 'Monday, 9 am. One meeting with the deputy prosecutor. Bring whatever you have, Cik Anis.'),
];

const List<ChatQuestion> _questions = [
  // Mum (friendly).
  ChatQuestion(id: 'q_mum_cook', contactId: 'mum', text: 'What are you cooking, Ma?', reply: [Line('Rendang, and extra for your freezer. Don\'t argue with your mother.', speaker: 'mum')]),
  ChatQuestion(id: 'q_mum_ayah', contactId: 'mum', need: _ch2, text: 'Is Ayah okay?', reply: [Line('He\'s quiet. He sits in your old room. He says our girl couldn\'t hurt a fly.', speaker: 'mum')]),

  // Zafran (friendly).
  ChatQuestion(id: 'q_zaf_pitch', contactId: 'zafran', text: 'Did they really love it?', reply: [Line('They asked if you could lead the launch. I said only if they pay us double.', speaker: 'zafran')]),
  ChatQuestion(id: 'q_zaf_hand', contactId: 'zafran', need: Need(done: {'e_bandaged_hand'}), text: 'How\'s your hand?', reply: [Line('Healing. Never trust a man who says he can cook.', speaker: 'zafran')]),
  ChatQuestion(
    id: 'q_zaf_police',
    contactId: 'zafran',
    need: Need(chapter: 3),
    text: 'Did the police tell you anything?',
    reply: [
      Line('Only that he was hit with something. A wrench, they said. I keep thinking about it.', speaker: 'zafran'),
      Line('Don\'t you think about it, Anis. Just get through this week.', speaker: 'zafran'),
    ],
    gives: ['e_zafran_slip'],
  ),
  ChatQuestion(id: 'q_zaf_bad1', contactId: 'zafran', bad: true, need: _ch2, text: 'Why are you being so nice to me?', reply: [Line('Because you\'re my best hire, and my friend, and you\'re in trouble. That\'s all.', speaker: 'zafran')]),
  ChatQuestion(id: 'q_zaf_bad2', contactId: 'zafran', bad: true, need: _ch2, text: 'Where were you on Friday night?', reply: [Line('At the gym till late, then bed. Anis, are you okay? Have you slept?', speaker: 'zafran')]),
  ChatQuestion(id: 'q_zaf_bad3', contactId: 'zafran', bad: true, need: _ch2, text: 'Do you think I did it?', reply: [Line('Never. Not for one second.', speaker: 'zafran')]),

  // Inspector Tan (friendly; never gives anything away).
  ChatQuestion(id: 'q_tan_weapon', contactId: 'tan', need: _ch2, text: 'What was he hit with?', reply: [Line('I told you, Cik Anis. We haven\'t released it, and I won\'t. Not even to you.', speaker: 'tan')]),
  ChatQuestion(id: 'q_tan_charge', contactId: 'tan', need: _ch2, text: 'What happens on the charge date?', reply: [Line('The deputy public prosecutor decides. If the evidence stands, you\'re charged.', speaker: 'tan')]),
  ChatQuestion(id: 'q_tan_teoh', contactId: 'tan', need: Need(done: {'e_teoh_eyes'}), text: 'Uncle Teoh can\'t see faces.', reply: [Line('Then bring me something better than his eyes. A doubt is not a name.', speaker: 'tan')]),

  // Danish.
  ChatQuestion(id: 'q_dan_hear', contactId: 'danish', need: _ch2, text: 'Did you hear anything on Friday?', reply: [Line('Headset on. I never hear anything. Sorry, kak.', speaker: 'danish')]),
  ChatQuestion(id: 'q_dan_stream', contactId: 'danish', need: Need(done: {'l_danish_asleep'}), text: 'Can you really get the stream back?', reply: [Line('Fourteen days, then it\'s gone for good. I\'m on it. Don\'t watch the bit where I cry.', speaker: 'danish')]),
  ChatQuestion(id: 'q_dan_bad1', contactId: 'danish', bad: true, need: _ch2BeforeDinner, text: 'What are you hiding, Danish?', reply: [Line('Nothing! Just… stuff. Not this stuff.', speaker: 'danish')]),
  ChatQuestion(id: 'q_dan_bad2', contactId: 'danish', bad: true, need: _ch2BeforeDinner, text: 'Why do you never leave your flat?', reply: [Line('Wow. Okay. Bye.', speaker: 'danish')]),
  ChatQuestion(id: 'q_dan_bad3', contactId: 'danish', bad: true, need: _ch2BeforeDinner, text: 'You were awake. You must have seen something.', reply: [Line('I was in my ROOM. With a HEADSET.', speaker: 'danish')]),

  // Kak Mira.
  ChatQuestion(id: 'q_mira_aleya', contactId: 'mira', need: _ch2, text: 'How is Aleya?', reply: [Line('Not sleeping. Drawing all night. I don\'t know what to do with her.', speaker: 'mira')]),
  ChatQuestion(id: 'q_mira_hairul', contactId: 'mira', need: _ch2, text: 'Did you know Hairul?', reply: [Line('To say hello, only. A sad man. He asked me about old cars once, can you imagine? I told him I take the bus.', speaker: 'mira')]),
  ChatQuestion(id: 'q_mira_bad1', contactId: 'mira', bad: true, need: _ch2, text: 'Where were you really on Friday?', reply: [Line('At work, Anis. Some of us work nights.', speaker: 'mira')]),
  ChatQuestion(id: 'q_mira_bad2', contactId: 'mira', bad: true, need: _ch2, text: 'You leave Aleya alone at night.', reply: [Line('Don\'t you tell me how to raise my daughter.', speaker: 'mira')]),
  ChatQuestion(id: 'q_mira_bad3', contactId: 'mira', bad: true, need: _ch2, text: 'Why were you in such a hurry on Friday?', reply: [Line('I\'m always in a hurry, sayang. Children and bills. You\'ll see.', speaker: 'mira')]),

  // Uncle Teoh.
  ChatQuestion(id: 'q_teoh_book', contactId: 'teoh', need: _ch2, text: 'Can I see your book?', reply: [Line('My book is for the committee. Not now, Anis. Please.', speaker: 'teoh')]),
  ChatQuestion(id: 'q_teoh_help', contactId: 'teoh', need: Need(done: {'e_teoh_eyes'}), text: 'Will you help me, Uncle?', reply: [Line('Whatever you need. I owe you that much.', speaker: 'teoh')]),
  ChatQuestion(id: 'q_teoh_bad1', contactId: 'teoh', bad: true, need: _ch2BeforeDinner, text: 'You got me arrested.', reply: [Line('I only wrote what I saw!', speaker: 'teoh')]),
  ChatQuestion(id: 'q_teoh_bad2', contactId: 'teoh', bad: true, need: _ch2BeforeDinner, text: 'Are you sure it was me?', reply: [Line('I know what I saw. Please don\'t ask me again.', speaker: 'teoh')]),
  ChatQuestion(id: 'q_teoh_bad3', contactId: 'teoh', bad: true, need: _ch2BeforeDinner, text: 'Why do you spy on everyone?', reply: [Line('It is not spying. It is the committee.', speaker: 'teoh')]),
];

/// The phone setup for the whole case.
const PhoneSetup unit901Phone = PhoneSetup(contacts: _contacts, questions: _questions, messages: _messages);
