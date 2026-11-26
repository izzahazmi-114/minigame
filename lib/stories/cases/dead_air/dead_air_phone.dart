import '../../engine/case_data.dart';
import '../../engine/phone_data.dart';

/// Rina's own phone. Some replies are small clues, but none is the only way
/// to a goal. Kak Liza's number appears once, with one word.

const Need _ch2 = Need(chapter: 1);
const Need _ch3 = Need(chapter: 2);
const Need _ch4 = Need(chapter: 3);
const Need _ainaCalled = Need(anyFlags: {'aina_trusted', 'aina_doubted'});

const List<Contact> _contacts = [
  Contact(id: 'jai', name: 'Jai (producer)', kind: ContactKind.friendly),
  Contact(id: 'kavitha', name: 'Inspector Kavitha', kind: ContactKind.friendly, appears: _ch2),
  Contact(id: 'aina', name: 'Aina Kamal', kind: ContactKind.suspect, appears: _ch2),
  Contact(id: 'hasnah', name: 'Puan Hasnah', kind: ContactKind.suspect, appears: _ch2),
  Contact(id: 'shahrul', name: 'Shahrul Azmi', kind: ContactKind.suspect, appears: _ch3),
  Contact(id: 'listeners', name: 'Lepak Listeners (WhatsApp)', kind: ContactKind.threat, appears: _ch2),
  Contact(id: 'liza', name: 'Kak Liza (SS2)', kind: ContactKind.threat, appears: _ainaCalled),
];

const List<IncomingMessage> _messages = [
  IncomingMessage(id: 'm_jai_tea', contactId: 'jai', text: 'Teh tarik\'s on your desk. Don\'t be late, DJ.'),
  IncomingMessage(
    id: 'm_kav_shahrul',
    contactId: 'kavitha',
    need: _ch2,
    text: 'For your statement, Cik Rina: Shahrul Azmi, 44. Two police reports by Puan Norliza this year. Neighbours heard him hammering on her door the Friday before. He has no alibi after midnight.',
    attach: 'e_shahrul_record',
  ),
  IncomingMessage(id: 'm_lis_stunt', contactId: 'listeners', need: _ch2, text: 'Ahmad (Klang): bro it was a stunt. ratings. 100%'),
  IncomingMessage(id: 'm_lis_kind', contactId: 'listeners', need: _ch2, text: 'Priya (Assunta): Kak Liza requested Siti Nurhaliza for my birthday last year. I didn\'t even know her. Al-Fatihah.'),
  IncomingMessage(id: 'm_jai_ok', contactId: 'jai', need: _ch2, text: 'You don\'t have to do tonight\'s show. I can do it. Just say.'),
  IncomingMessage(id: 'm_aina_roster', contactId: 'aina', need: _ainaCalled, text: 'My roster. Ward 6B, Ampang Hospital, Fri 9 pm to Sat 7 am. Ask them.', attach: 'e_aina_alibi'),
  IncomingMessage(id: 'm_liza_stop', contactId: 'liza', need: _ainaCalled, text: 'stop', attach: 'e_stop_text'),
  IncomingMessage(id: 'm_aina_weather', contactId: 'aina', need: _ch4, text: 'Checked MetMalaysia. PJ: no rain at all this Friday night. The Friday before, it poured from 1 till 3.', attach: 'e_dry_night'),
  IncomingMessage(id: 'm_lis_depot', contactId: 'listeners', need: Need(flags: {'air_liza_4'}), text: 'Azman (LRT depot): the board, as promised. Last Fri: concert service till 2:00 am. This Fri: last train 11:58 pm.', attach: 'e_depot_tip'),
  IncomingMessage(id: 'm_jai_home', contactId: 'jai', need: Need(chapter: 4), text: 'Get home safe. Text me when you\'re in. I mean it.'),
  IncomingMessage(id: 'm_lis_cruel', contactId: 'listeners', need: _ch3, text: '+60 12-xxx: maybe Rina should stop playing detective before someone else gets hurt'),
];

const List<ChatQuestion> _questions = [
  // Jai.
  ChatQuestion(id: 'q_jai_ok', contactId: 'jai', text: 'Are you okay?', reply: [Line('Me? I\'m fine. I\'m worried about you. Eat something.', speaker: 'jai')]),
  ChatQuestion(id: 'q_jai_liza', contactId: 'jai', need: _ch2, text: 'Did you ever talk to Kak Liza off air?', reply: [Line('Every Friday, when I screened her. Two minutes of gossip, then I put her through to you. She liked you best.', speaker: 'jai')]),
  ChatQuestion(id: 'q_jai_bad1', contactId: 'jai', bad: true, need: _ch2, text: 'Where were you before the show?', reply: [Line('Edit suite, from half ten. Same as always. Why?', speaker: 'jai')]),
  ChatQuestion(id: 'q_jai_bad2', contactId: 'jai', bad: true, need: _ch2, text: 'Why did you want to clean up the call?', reply: [Line('So you wouldn\'t have to hear her like that again. That\'s all, Rina.', speaker: 'jai')]),
  ChatQuestion(id: 'q_jai_bad3', contactId: 'jai', bad: true, need: _ch3, text: 'Do you know who won the contests?', reply: [Line('Listeners! Lucky ones. I just read the names out.', speaker: 'jai')]),

  // Inspector Kavitha.
  ChatQuestion(id: 'q_kav_time', contactId: 'kavitha', need: _ch2, text: 'How sure are you about 2:10?', reply: [Line('The pathologist gives us ten till two. Your call narrows it. Without it, it\'s a wide window.', speaker: 'kavitha')]),
  ChatQuestion(id: 'q_kav_phone', contactId: 'kavitha', need: _ch2, text: 'Did you find her phone?', reply: [Line('No. Whoever pushed her took it.', speaker: 'kavitha')]),

  // Aina.
  ChatQuestion(id: 'q_aina_sister', contactId: 'aina', need: _ch2, text: 'What was she like?', reply: [Line('Bossy. Funny. Did everybody\'s accounts for free. She once paid my rent for six months and never told our mother.', speaker: 'aina')]),
  ChatQuestion(id: 'q_aina_code', contactId: 'aina', need: _ch2, text: 'Did you two have secrets?', reply: [Line('When I was eight she made up a code to teach me spelling. Shift every letter along. She still wrote in it, to annoy me.', speaker: 'aina')]),
  ChatQuestion(id: 'q_aina_bad1', contactId: 'aina', bad: true, need: _ch2, text: 'What did you fight about?', reply: [Line('Money for the flat. It doesn\'t matter now, does it?', speaker: 'aina')]),
  ChatQuestion(id: 'q_aina_bad2', contactId: 'aina', bad: true, need: _ch2, text: 'Do you get the flat now?', reply: [Line('Wow. Okay.', speaker: 'aina')]),
  ChatQuestion(id: 'q_aina_bad3', contactId: 'aina', bad: true, need: _ch2, text: 'Where were you on Friday night?', reply: [Line('At work. Like I told the police. Twice.', speaker: 'aina')]),

  // Puan Hasnah.
  ChatQuestion(id: 'q_has_show', contactId: 'hasnah', need: _ch2, text: 'Is my show safe?', reply: [Line('Your show has never been so popular. That\'s the problem. Let me think.', speaker: 'hasnah')]),
  ChatQuestion(id: 'q_has_liza', contactId: 'hasnah', need: _ch2, text: 'Did Kak Liza ever come to you about the accounts?', reply: [Line('She asked for a meeting. Monday. I said fine. I never found out what about.', speaker: 'hasnah')]),
  ChatQuestion(id: 'q_has_bad1', contactId: 'hasnah', bad: true, need: _ch2, text: 'Did you stage the call?', reply: [Line('How dare you.', speaker: 'hasnah')]),
  ChatQuestion(id: 'q_has_bad2', contactId: 'hasnah', bad: true, need: _ch2, text: 'Are you selling the station?', reply: [Line('That is none of your business, Rina.', speaker: 'hasnah')]),
  ChatQuestion(id: 'q_has_bad3', contactId: 'hasnah', bad: true, need: _ch2, text: 'Why do you care about ratings so much?', reply: [Line('Because ratings pay your salary.', speaker: 'hasnah')]),

  // Shahrul.
  ChatQuestion(id: 'q_sha_friday', contactId: 'shahrul', need: _ch3, text: 'Were you at her door the Friday before?', reply: [Line('Yes. I was drunk. I banged and banged and she wouldn\'t open, and then I went home. I never went back. I swear on my mother.', speaker: 'shahrul')]),
  ChatQuestion(id: 'q_sha_night', contactId: 'shahrul', need: _ch3, text: 'Where were you this Friday?', reply: [Line('Driving. Just driving. I do that when I can\'t sleep. Nobody saw me. I know how it looks.', speaker: 'shahrul')]),
  ChatQuestion(id: 'q_sha_bad1', contactId: 'shahrul', bad: true, need: _ch3, text: 'Why couldn\'t you leave her alone?', reply: [Line('You don\'t know anything about us.', speaker: 'shahrul')]),
  ChatQuestion(id: 'q_sha_bad2', contactId: 'shahrul', bad: true, need: _ch3, text: 'Did you hurt her?', reply: [Line('No! Not ever. Not like that.', speaker: 'shahrul')]),
  ChatQuestion(id: 'q_sha_bad3', contactId: 'shahrul', bad: true, need: _ch3, text: 'Who else would have done it?', reply: [Line('That\'s the police\'s job. And apparently yours.', speaker: 'shahrul')]),
];

/// The phone setup for the whole case.
const PhoneSetup deadAirPhone = PhoneSetup(contacts: _contacts, questions: _questions, messages: _messages);
