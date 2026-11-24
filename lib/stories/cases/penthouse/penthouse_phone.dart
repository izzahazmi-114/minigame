import '../../engine/case_data.dart';
import '../../engine/phone_data.dart';

/// Inspector Tan Mei Ling's phone: contacts, chats, messages, and the
/// phones seized as evidence.

const List<Contact> _contacts = [
  Contact(id: 'aisyah', name: 'Aisyah (Danial\'s sister)', kind: ContactKind.friendly),
  Contact(id: 'wong', name: 'Dr. Wong (forensics)', kind: ContactKind.friendly, appears: Need(done: {'p1_balcony'})),
  Contact(id: 'sofia', name: 'Sofia Rahman', kind: ContactKind.suspect, appears: Need(chapter: 1)),
  Contact(id: 'priya', name: 'Priya Nair', kind: ContactKind.suspect, appears: Need(chapter: 1)),
  Contact(id: 'faiz', name: 'Faiz Ismail', kind: ContactKind.suspect, appears: Need(chapter: 1)),
  Contact(id: 'kamal', name: 'Encik Kamal', kind: ContactKind.suspect, appears: Need(chapter: 1)),
  Contact(id: 'ryan', name: 'Ryan Lee', kind: ContactKind.suspect, appears: Need(chapter: 1)),
  Contact(id: 'unknown', name: 'Unknown number', kind: ContactKind.threat, appears: Need(done: {'p8_edited'})),
];

const List<IncomingMessage> _messages = [
  IncomingMessage(id: 'm_aisyah_hello', contactId: 'aisyah', text: 'Inspector, thank you for coming. Danial was scared of heights. He NEVER went near that rail. Please.'),
  IncomingMessage(id: 'm_wong_hello', contactId: 'wong', need: Need(done: {'p1_balcony'}), text: 'Dr. Wong, forensics. Got your photos. We lifted a clear print off the rail glass. Compare it with his card.'),
  IncomingMessage(
    id: 'm_wong_rail',
    contactId: 'wong',
    need: Need(done: {'p2_rail_print'}),
    text: 'Confirmed: the rail print is NOT Danial\'s. Whorl, 12 ridges, with an old scar across it. Someone else gripped that rail.',
    attach: 'e_not_danial',
  ),
  IncomingMessage(id: 'm_aisyah_lion', contactId: 'aisyah', need: Need(done: {'e_lion_statement'}), text: 'Lion Gate?? Danial asked me last week if I\'d ever heard that name. He looked so scared.'),
  IncomingMessage(id: 'm_threat', contactId: 'unknown', need: Need(done: {'p8_edited'}), text: 'Stop digging, Inspector.'),
  IncomingMessage(id: 'm_wong_screen', contactId: 'wong', need: Need(done: {'p10_phone_print'}), text: 'The print on Priya\'s screen is Ryan Lee\'s. Same scar as the rail. That\'s two places he says he never touched.'),
  IncomingMessage(id: 'm_aisyah_airport', contactId: 'aisyah', need: Need(done: {'p12_board'}), text: 'Ryan\'s car just left for the airport. His flight is at 6. PLEASE.'),
];

const List<ChatQuestion> _questions = [
  // Aisyah (friendly).
  ChatQuestion(id: 'q_ais_enemies', contactId: 'aisyah', text: 'Did Danial have enemies?', reply: [Line('Investors were angry, money had gone missing. And Ryan. They\'d been fighting for weeks. Danial wanted him out.', speaker: 'aisyah')]),
  ChatQuestion(id: 'q_ais_slip', contactId: 'aisyah', need: Need(done: {'e_rail_scuffs'}), text: 'Could he have slipped?', reply: [Line('Slipped? He wouldn\'t stand within two metres of that rail. He made me move the chairs away from it.', speaker: 'aisyah')]),

  // Dr. Wong (friendly).
  ChatQuestion(id: 'q_wong_lock', contactId: 'wong', need: Need(done: {'e_lock_panel'}), text: 'Can that smart lock be set from outside?', reply: [Line('From the app, yes. From any phone logged into the home account. Find out whose phones are on it.', speaker: 'wong')]),
  ChatQuestion(id: 'q_wong_cuff', contactId: 'wong', need: Need(done: {'e_cufflink'}), text: 'Anything on the cufflink?', reply: [Line('Snapped clasp, fresh. It came off in a struggle, not at dinner.', speaker: 'wong')]),

  // Sofia.
  ChatQuestion(
    id: 'q_sofia_photos',
    contactId: 'sofia',
    need: Need(done: {'e_lipstick_glass'}),
    text: 'Did you take photos tonight?',
    reply: [Line('Loads. Here, the last one I took before I left. 11:57.', speaker: 'sofia'), Line('The photo shows the study through an open door. On the desk, a phone sits on its charger. Priya\'s, by the case.')],
    gives: ['e_charger_photo'],
  ),
  ChatQuestion(id: 'q_sofia_glass', contactId: 'sofia', need: Need(done: {'e_lipstick_glass'}), text: 'Your glass was on the balcony.', reply: [Line('We argued at 11:30. I left him out there at 11:40, alive and annoyed. Check the lift camera.', speaker: 'sofia')]),
  ChatQuestion(id: 'q_sofia_bad1', contactId: 'sofia', bad: true, need: Need(chapter: 1), text: 'Did you push him?', reply: [Line('You think I\'d kill him over a breakup? Wow.', speaker: 'sofia')]),
  ChatQuestion(id: 'q_sofia_bad2', contactId: 'sofia', bad: true, need: Need(chapter: 1), text: 'Jealous ex. Classic motive.', reply: [Line('Stop. Just stop.', speaker: 'sofia')]),
  ChatQuestion(id: 'q_sofia_bad3', contactId: 'sofia', bad: true, need: Need(chapter: 1), text: 'Where were you REALLY at 11:58?', reply: [Line('I told you. I\'m done answering the same question.', speaker: 'sofia')]),

  // Priya.
  ChatQuestion(id: 'q_priya_smart', contactId: 'priya', need: Need(chapter: 1), text: "Who manages Danial's smart-home?", reply: [Line('Me, day to day. But Ryan set the whole system up. He has the admin account. He can do anything on it.', speaker: 'priya')]),
  ChatQuestion(
    id: 'q_priya_pin',
    contactId: 'priya',
    need: Need(done: {'e_charger_photo'}, chapter: 4),
    text: 'I need to look inside your phone.',
    reply: [Line('…Fine. Take it. The PIN is 2207, my birthday. I have nothing to hide.', speaker: 'priya')],
    unlocksPhone: 'priya_phone',
  ),
  ChatQuestion(id: 'q_priya_bad1', contactId: 'priya', bad: true, need: Need(chapter: 1), text: 'You control everything. Convenient, no?', reply: [Line('I work for him. Worked. Please don\'t.', speaker: 'priya')]),
  ChatQuestion(id: 'q_priya_bad2', contactId: 'priya', bad: true, need: Need(chapter: 1), text: 'Assistants know where the bodies are buried.', reply: [Line('That\'s a horrible thing to say tonight.', speaker: 'priya')]),
  ChatQuestion(id: 'q_priya_bad3', contactId: 'priya', bad: true, need: Need(chapter: 1), text: 'Were you in love with him?', reply: [Line('What? No! I\'m not talking to you like this.', speaker: 'priya')]),

  // Faiz.
  ChatQuestion(id: 'q_faiz_camera', contactId: 'faiz', need: Need(done: {'e_camera_off'}), text: 'Why was camera 30-C off?', reply: [Line('Someone said maintenance… I didn\'t check. Please, I have kids, ma\'am.', speaker: 'faiz')]),
  ChatQuestion(
    id: 'q_faiz_bribe',
    contactId: 'faiz',
    need: Need(done: {'e_bribe'}),
    text: 'RM 2,000 from Lion Gate. Explain.',
    reply: [Line('A man in a hoodie gave me an envelope. Switch off 30-C, change one line in the log. That\'s all! I didn\'t know someone would die!', speaker: 'faiz')],
  ),
  ChatQuestion(id: 'q_faiz_bad1', contactId: 'faiz', bad: true, need: Need(chapter: 1), text: 'Who paid you?', reply: [Line('Nobody paid me! I want a union rep.', speaker: 'faiz')]),
  ChatQuestion(id: 'q_faiz_bad2', contactId: 'faiz', bad: true, need: Need(chapter: 1), text: 'Night guards see everything. You saw it.', reply: [Line('I saw screens. That\'s all.', speaker: 'faiz')]),
  ChatQuestion(id: 'q_faiz_bad3', contactId: 'faiz', bad: true, need: Need(chapter: 1), text: 'You\'ll lose your job over this.', reply: [Line('Then I\'ve got nothing more to say.', speaker: 'faiz')]),

  // Kamal.
  ChatQuestion(id: 'q_kamal_why', contactId: 'kamal', need: Need(chapter: 1), text: 'Why were you at the party?', reply: [Line('My four million went into PayLah and vanished. I came to make Danial look me in the eye.', speaker: 'kamal')]),
  ChatQuestion(
    id: 'q_kamal_money',
    contactId: 'kamal',
    need: Need(done: {'e_lion_statement'}),
    text: 'Show me where your money went.',
    reply: [Line('Here. My transfer slip: RM 4 million to PayLah\'s client account. Not to any "Lion Gate". I was robbed too, Inspector.', speaker: 'kamal')],
    gives: ['e_kamal_slip'],
  ),
  ChatQuestion(id: 'q_kamal_bad1', contactId: 'kamal', bad: true, need: Need(chapter: 1), text: 'You threatened him in a voice note.', reply: [Line('Angry words are not murder, Inspector.', speaker: 'kamal')]),
  ChatQuestion(id: 'q_kamal_bad2', contactId: 'kamal', bad: true, need: Need(chapter: 1), text: 'Revenge is a strong motive.', reply: [Line('Speak to my lawyer about motives.', speaker: 'kamal')]),
  ChatQuestion(id: 'q_kamal_bad3', contactId: 'kamal', bad: true, need: Need(chapter: 1), text: 'Rich men don\'t like losing.', reply: [Line('I don\'t like being insulted either.', speaker: 'kamal')]),

  // Ryan.
  ChatQuestion(id: 'q_ryan_call', contactId: 'ryan', need: Need(done: {'e_ryan_call'}), text: 'You called Danial at 11:56. Why?', reply: [Line('To… wish him luck. For the speech. He didn\'t pick up.', speaker: 'ryan')]),
  ChatQuestion(id: 'q_ryan_cuff', contactId: 'ryan', need: Need(done: {'e_ryan_cuff'}), text: 'Where is your other cufflink?', reply: [Line('Must have lost it. It\'s a party, Inspector.', speaker: 'ryan')]),
  ChatQuestion(
    id: 'q_ryan_lion',
    contactId: 'ryan',
    need: Need(done: {'e_lion_owner'}),
    text: 'Who owns Lion Gate Ventures?',
    reply: [Line('Lion Gate? That company has nothing to do with London—', speaker: 'ryan'), Line('I mean. Never heard of it.', speaker: 'ryan')],
    gives: ['l_ryan_london'],
  ),
  ChatQuestion(id: 'q_ryan_bad1', contactId: 'ryan', bad: true, need: Need(chapter: 1), text: 'Did you kill your partner?', reply: [Line('Wow. My best friend is dead and you ask me that.', speaker: 'ryan')]),
  ChatQuestion(id: 'q_ryan_bad2', contactId: 'ryan', bad: true, need: Need(chapter: 1), text: 'He was pushing you out. Must hurt.', reply: [Line('Business is business.', speaker: 'ryan')]),
  ChatQuestion(id: 'q_ryan_bad3', contactId: 'ryan', bad: true, need: Need(chapter: 1), text: 'Your story has holes.', reply: [Line('Then fill them without me.', speaker: 'ryan')]),
];

const SeizedPhone _danialPhone = SeizedPhone(
  id: 'danial_phone',
  owner: 'danial',
  title: "Danial's phone",
  unlockPuzzleId: 'p5_unlock',
  items: [
    PhoneItem(id: 'dp_lawyer', app: PhoneApp.messages, title: 'Encik Hafiz (lawyer)', time: '23:41', body: 'Me: After the party I\'m going to the police about the money. I have proof. Can you meet me at 9?', evidenceId: 'e_lawyer_msg'),
    PhoneItem(id: 'dp_mama', app: PhoneApp.messages, title: 'Mama', time: '20:15', body: 'Mama: Jangan lupa makan, sayang. So proud of you. ❤️'),
    PhoneItem(id: 'dp_sofia', app: PhoneApp.messages, title: 'Sofia', time: '21:02', body: 'Sofia: I\'m coming to drop your keys. Don\'t make it weird.'),
    PhoneItem(id: 'dp_ryan_call', app: PhoneApp.calls, title: 'Ryan Lee', time: '23:56', body: 'Missed call · Ryan Lee · 23:56. Two minutes before the lights went out.', evidenceId: 'e_ryan_call'),
    PhoneItem(id: 'dp_aisyah_call', app: PhoneApp.calls, title: 'Aisyah', time: '21:10', body: 'Outgoing call · Aisyah · 4 min'),
    PhoneItem(id: 'dp_launch', app: PhoneApp.gallery, title: 'IMG_2201', time: '22:30', body: 'A selfie with the whole team in front of the PayLah banner. Ryan is the only one not smiling.'),
    PhoneItem(id: 'dp_cat', app: PhoneApp.gallery, title: 'IMG_2190', time: '08:12', body: 'His cat, Milo, asleep in a laptop bag.'),
    PhoneItem(id: 'dp_invoice', app: PhoneApp.deleted, title: 'Deleted photo', time: '23:45', body: 'A photo of an invoice: "LION GATE VENTURES. Consulting services. RM 4,000,000." Deleted at 23:45.', evidenceId: 'e_invoice_deleted'),
    PhoneItem(id: 'dp_office', app: PhoneApp.location, title: 'PayLah office, Bangsar', time: '18:30', body: 'Left the office at 18:30, arrived Menara Seri at 19:05.'),
    PhoneItem(id: 'dp_lights', app: PhoneApp.smartHome, title: 'Living room lights', time: '20:00', body: 'Scene "Party" turned on by Danial\'s phone.'),
  ],
);

const SeizedPhone _priyaPhone = SeizedPhone(
  id: 'priya_phone',
  owner: 'priya',
  title: "Priya's phone",
  pin: '2207',
  items: [
    PhoneItem(id: 'pp_mum', app: PhoneApp.messages, title: 'Amma', time: '22:10', body: 'Amma: Come home safe, kanna. Don\'t work too late.'),
    PhoneItem(id: 'pp_danial', app: PhoneApp.messages, title: 'Danial', time: '19:40', body: 'Danial: Can you book lunch with Encik Kamal on Tuesday? Somewhere quiet.'),
    PhoneItem(id: 'pp_call', app: PhoneApp.calls, title: 'Grab driver', time: '18:55', body: 'Incoming · 1 min'),
    PhoneItem(id: 'pp_selfie', app: PhoneApp.gallery, title: 'IMG_8812', time: '21:30', body: 'A selfie at the bar holding up the PayLah cake. Behind her, Ryan is glancing at the study door.'),
    PhoneItem(
      id: 'pp_smarthome',
      app: PhoneApp.smartHome,
      title: 'Activity: Danial\'s penthouse',
      time: '23:58',
      body: '23:58:02  Scene "Blackout"  ·  23:58:20  Lock balcony door.\nSigned in as: admin R.LEE (added to this phone 23:57).',
      evidenceId: 'e_priya_smarthome',
    ),
  ],
);

/// The phone setup for the whole case.
const PhoneSetup penthousePhone = PhoneSetup(contacts: _contacts, questions: _questions, messages: _messages, phones: [_danialPhone, _priyaPhone]);
