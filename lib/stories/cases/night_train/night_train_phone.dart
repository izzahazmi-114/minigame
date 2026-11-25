import '../../engine/case_data.dart';
import '../../engine/phone_data.dart';

/// Inspector Tan's phone on the night train. Chats here are colour and
/// small tells only: every clue the case needs is found somewhere else.

const List<Contact> _contacts = [
  Contact(id: 'wong', name: 'Dr. Wong (forensics, KL)', kind: ContactKind.friendly),
  Contact(id: 'roslan', name: 'Encik Roslan (inspector)', kind: ContactKind.suspect, appears: Need(chapter: 1)),
  Contact(id: 'weijie', name: 'Lim Wei Jie', kind: ContactKind.suspect, appears: Need(chapter: 1)),
  Contact(id: 'salmah', name: 'Puan Salmah', kind: ContactKind.suspect, appears: Need(chapter: 1)),
  Contact(id: 'victor', name: 'Victor Chan', kind: ContactKind.suspect, appears: Need(chapter: 1)),
  Contact(id: 'nurul', name: 'Nurul (attendant)', kind: ContactKind.suspect, appears: Need(chapter: 1), closedBy: Need(done: {'e_nurul_found'})),
];

const List<IncomingMessage> _messages = [
  IncomingMessage(id: 'm_wong_hello', contactId: 'wong', need: Need(done: {'p1_cabin7'}), text: 'Got your photos, Mei Ling. On holiday for three hours and you find a body. Keep your gloves on. Ask me anything.'),
  IncomingMessage(id: 'm_nurul_meet', contactId: 'nurul', need: Need(chapter: 3), text: "Inspector, I saw who went into Cabin 6. Not a passenger. Meet me at the pantry after Ipoh. Don't tell anyone."),
  IncomingMessage(id: 'm_wong_lifts', contactId: 'wong', need: Need(done: {'p10_timetable'}), text: "Send me the lifts. I'll talk you through the features."),
];

const List<ChatQuestion> _questions = [
  // Dr. Wong (friendly).
  ChatQuestion(id: 'q_wong_tea', contactId: 'wong', need: Need(done: {'e_tea_cup'}), text: 'A bitter smell in his tea?', reply: [Line('Crushed sleeping pills, most likely. In hot sweet tea you\'d barely taste them. He\'d have been deeply asleep within half an hour.', speaker: 'wong')]),
  ChatQuestion(id: 'q_wong_cause', contactId: 'wong', need: Need(done: {'p1_cabin7'}), text: 'Did the pills kill him?', reply: [Line('From your photos, I doubt it. The pills put him to sleep. Someone else did the rest. A pillow, I\'d guess.', speaker: 'wong')]),
  ChatQuestion(id: 'q_wong_wool', contactId: 'wong', need: Need(done: {'e_wool'}), text: 'Navy wool on a door latch?', reply: [Line('Snagged, not dropped. From a sleeve or a cuff, I\'d say. Bag it.', speaker: 'wong')]),
  ChatQuestion(id: 'q_wong_nurul', contactId: 'wong', need: Need(done: {'e_nurul_found'}), text: 'They killed the attendant.', reply: [Line('I\'m so sorry, Mei Ling. Lock the van and keep everyone out of it until the border.', speaker: 'wong'), Line('And lock your own door tonight. Please.', speaker: 'wong')]),
  ChatQuestion(id: 'q_wong_cuff', contactId: 'wong', need: Need(done: {'e_spare_jacket'}), text: 'A torn navy cuff. Same wool?', reply: [Line('Same navy, same twist, from your photos. The lab will confirm it. Bag the jacket.', speaker: 'wong')]),

  // Roslan.
  ChatQuestion(id: 'q_ros_tunnel', contactId: 'roslan', need: Need(chapter: 1), text: 'When were we in the tunnel?', reply: [Line('Berkelah Tunnel. In at 11:15, out at 11:21. Six minutes exactly. You could set your watch by it.', speaker: 'roslan')]),
  ChatQuestion(id: 'q_ros_judge', contactId: 'roslan', need: Need(chapter: 1), text: 'Did you know the judge?', reply: [Line('Only as a passenger. He rides with us every year on the same date. Always polite. Always Cabin 7.', speaker: 'roslan')]),
  ChatQuestion(id: 'q_ros_keys', contactId: 'roslan', need: Need(done: {'e_connecting_door'}, chapter: 1), text: 'Who carries staff keys?', reply: [Line('Me, Nurul, the conductor and the guard. One staff key opens every cabin, connecting doors too.', speaker: 'roslan')]),
  ChatQuestion(id: 'q_ros_bad1', contactId: 'roslan', bad: true, need: Need(chapter: 1), text: 'Staff see everything. What are you hiding?', reply: [Line('Nothing, Inspector. I\'m trying to help you.', speaker: 'roslan')]),
  ChatQuestion(id: 'q_ros_bad2', contactId: 'roslan', bad: true, need: Need(chapter: 1), text: 'Your log could say anything.', reply: [Line('Twenty-two years I\'ve kept that log. I\'d rather you didn\'t.', speaker: 'roslan')]),
  ChatQuestion(id: 'q_ros_bad3', contactId: 'roslan', bad: true, need: Need(chapter: 1), text: 'You could get into any cabin you liked.', reply: [Line('So could every attendant on this line. I\'d thank you not to say it so loud, Inspector.', speaker: 'roslan')]),

  // Wei Jie.
  ChatQuestion(id: 'q_wj_uncle', contactId: 'weijie', need: Need(chapter: 1), text: 'What was your uncle like?', reply: [Line('Strict. Fair, he always said. He never forgave anyone anything, including me.', speaker: 'weijie')]),
  ChatQuestion(id: 'q_wj_sleep', contactId: 'weijie', need: Need(chapter: 1), text: 'Did you hear anything in the tunnel?', reply: [Line('I took a pill for the train. I heard nothing till Nurul screamed.', speaker: 'weijie')]),
  ChatQuestion(id: 'q_wj_money', contactId: 'weijie', need: Need(done: {'l_weijie_cabin'}), text: 'How much do you owe?', reply: [Line('Eighty thousand. A business that went wrong. He said a judge\'s nephew should know better.', speaker: 'weijie')]),
  ChatQuestion(id: 'q_wj_bad1', contactId: 'weijie', bad: true, need: Need(chapter: 1), text: 'You inherit everything. Convenient.', reply: [Line('My uncle is dead and you\'re doing sums?', speaker: 'weijie')]),
  ChatQuestion(id: 'q_wj_bad2', contactId: 'weijie', bad: true, need: Need(chapter: 1), text: 'Did you kill him for the money?', reply: [Line('No! I want a lawyer.', speaker: 'weijie')]),
  ChatQuestion(id: 'q_wj_bad3', contactId: 'weijie', bad: true, need: Need(chapter: 1), text: 'He said no, so you made sure.', reply: [Line('Say that again and I\'m not saying another word.', speaker: 'weijie')]),

  // Salmah.
  ChatQuestion(id: 'q_sal_son', contactId: 'salmah', need: Need(chapter: 1), text: 'Tell me about your son.', reply: [Line('Hafiz. Twenty-two when Rahim sent him away for eight years. For a fight outside a mamak. He\'s out now. He drives a lorry.', speaker: 'salmah')]),
  ChatQuestion(id: 'q_sal_seen', contactId: 'salmah', need: Need(chapter: 1), text: 'Who saw you in the dining car?', reply: [Line('The counter boy. He made me three teh tarik. Ask him how badly I tip.', speaker: 'salmah')]),
  ChatQuestion(id: 'q_sal_knew', contactId: 'salmah', need: Need(chapter: 1), text: 'Did you know he\'d be on this train?', reply: [Line('No. I saw him board at KL Sentral and nearly got off again. I\'m going to my sister in Alor Setar.', speaker: 'salmah')]),
  ChatQuestion(id: 'q_sal_bad1', contactId: 'salmah', bad: true, need: Need(chapter: 1), text: 'You hated him. That\'s a motive.', reply: [Line('Half of Malaysia had a motive, Inspector.', speaker: 'salmah')]),
  ChatQuestion(id: 'q_sal_bad2', contactId: 'salmah', bad: true, need: Need(chapter: 1), text: 'A mother would do anything.', reply: [Line('Don\'t you talk about my son like that.', speaker: 'salmah')]),
  ChatQuestion(id: 'q_sal_bad3', contactId: 'salmah', bad: true, need: Need(chapter: 1), text: 'You\'ve waited years for tonight.', reply: [Line('I\'ve waited years for nothing, Inspector. Leave me be.', speaker: 'salmah')]),

  // Victor.
  ChatQuestion(id: 'q_vic_cabin', contactId: 'victor', need: Need(chapter: 1), text: 'What were you doing in the tunnel?', reply: [Line('Typing, headphones on. Deadline. The man in Cabin 4 banged on the wall twice.', speaker: 'victor')]),
  ChatQuestion(id: 'q_vic_story', contactId: 'victor', need: Need(done: {'l_victor_judge'}), text: 'Why the Rosli Hassan case?', reply: [Line('One witness, never cross-examined, and he bought a house a year later. I think Rosli was framed. I can\'t prove it.', speaker: 'victor')]),
  ChatQuestion(id: 'q_vic_train', contactId: 'victor', need: Need(done: {'l_victor_judge'}), text: 'Why this train?', reply: [Line('He takes it every year on this date, to his wife\'s grave. Anyone who\'s studied him knows that.', speaker: 'victor')]),
  ChatQuestion(id: 'q_vic_bad1', contactId: 'victor', bad: true, need: Need(chapter: 1), text: 'Journalists will do anything for a story.', reply: [Line('Not murder. That\'s your department\'s cliché, not mine.', speaker: 'victor')]),
  ChatQuestion(id: 'q_vic_bad2', contactId: 'victor', bad: true, need: Need(chapter: 1), text: 'A dead judge sells papers.', reply: [Line('Wow. We\'re done for tonight.', speaker: 'victor')]),
  ChatQuestion(id: 'q_vic_bad3', contactId: 'victor', bad: true, need: Need(chapter: 1), text: 'Did you kill him for the scoop?', reply: [Line('Talk to my editor.', speaker: 'victor')]),

  // Nurul.
  ChatQuestion(id: 'q_nur_tea', contactId: 'nurul', need: Need(chapter: 1), text: 'Tell me about his tea.', reply: [Line('He always asks for late tea, every year. I left it at his door at 10:50 and knocked. Then I brought more at 11:40, and…', speaker: 'nurul')]),
  ChatQuestion(id: 'q_nur_tunnel', contactId: 'nurul', need: Need(chapter: 1), text: 'Did you see anything in the tunnel?', reply: [Line('Just staff going about. Normal things. I was folding sheets.', speaker: 'nurul')]),
  ChatQuestion(id: 'q_nur_key', contactId: 'nurul', need: Need(chapter: 1), text: 'Where is your master key?', reply: [Line('On my belt. It never leaves me, Inspector. Never.', speaker: 'nurul')]),
  ChatQuestion(id: 'q_nur_card', contactId: 'nurul', need: Need(done: {'l_roslan_card'}), text: 'Did you borrow Roslan\'s card?', reply: [Line('His card? Why would I need his card? I have my own.', speaker: 'nurul'), Line('Inspector… can I talk to you later? Not now.', speaker: 'nurul')]),
  ChatQuestion(id: 'q_nur_bad1', contactId: 'nurul', bad: true, need: Need(chapter: 1), text: 'You were right outside his cabin.', reply: [Line('I work there! Please.', speaker: 'nurul')]),
  ChatQuestion(id: 'q_nur_bad2', contactId: 'nurul', bad: true, need: Need(chapter: 1), text: 'You found him. Very convenient.', reply: [Line('I found him dead. I can still see it.', speaker: 'nurul')]),
];

/// Nurul's phone, found behind a cage in the luggage van (P7, P8).
const SeizedPhone _nurulPhone = SeizedPhone(
  id: 'nurul_phone',
  owner: 'nurul',
  title: "Nurul's phone",
  unlockPuzzleId: 'p8_nurul_phone',
  items: [
    PhoneItem(id: 'np_draft', app: PhoneApp.messages, title: 'Inspector Tan (draft)', time: '1:33 am', body: 'Not sent: "It was the"', evidenceId: 'e_unsent_draft'),
    PhoneItem(id: 'np_mak', app: PhoneApp.messages, title: 'Mak', time: '9:48 pm', body: 'Mak: Dah naik kereta api? Jaga diri, adik. Sleep a little if you can.'),
    PhoneItem(id: 'np_roster', app: PhoneApp.messages, title: 'Kak Ros (roster)', time: '6:02 pm', body: 'Kak Ros: You\'re on the Bintang tonight and again Friday. Sorry sayang!'),
    PhoneItem(id: 'np_call', app: PhoneApp.calls, title: 'Mak', time: '9:50 pm', body: 'Outgoing call · Mak · 3 min'),
    PhoneItem(id: 'np_selfie', app: PhoneApp.gallery, title: 'IMG_0402', time: '9:41 pm', body: 'A selfie on the platform at KL Sentral, in her new uniform, grinning.'),
    PhoneItem(
      id: 'np_photo',
      app: PhoneApp.deleted,
      title: 'IMG_0415',
      time: '11:15 pm',
      body: 'Blurry, taken from the linen cupboard: a navy staff-jacket sleeve going into Cabin 6. The cuff is torn. Deleted at 1:36 am.',
      evidenceId: 'e_photo_1115',
    ),
    PhoneItem(id: 'np_deleted', app: PhoneApp.deleted, title: 'Deleted 1:36 am', time: '1:36 am', body: 'The photo was deleted at 1:36 am, after Nurul went to the van. Someone else had her phone by then.', evidenceId: 'e_photo_deleted'),
  ],
);

/// The phone setup for the whole case.
const PhoneSetup nightTrainPhone = PhoneSetup(contacts: _contacts, questions: _questions, messages: _messages, phones: [_nurulPhone]);
