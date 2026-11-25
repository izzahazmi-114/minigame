import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_check.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/phone_data.dart';
import 'package:minigame/stories/engine/story_runner.dart';

import 'fixtures.dart';

StoryRunner phoneRunner([CaseProgress? p]) => StoryRunner(testPhoneCase(), p ?? CaseProgress())..advance();

List<String> ids(List<ChatQuestion> qs) => [for (final q in qs) q.id];

void main() {
  test('the phone fixture is valid', () {
    expect(validateCase(testPhoneCase()), isEmpty);
  });

  test('questions appear only when their need is met', () {
    final r = phoneRunner();
    expect(ids(r.availableQuestions('ali')), ['q_bad1', 'q_bad2']);
    r.inspect('mat');
    expect(ids(r.availableQuestions('ali')), ['q_good', 'q_bad1', 'q_bad2', 'q_bad3']);
  });

  test('asking twice counts once', () {
    final r = phoneRunner();
    final first = r.ask('q_bad1');
    final again = r.ask('q_bad1');
    expect(first.reply, isNotEmpty);
    expect(again.reply, isEmpty);
    expect(r.patience('ali'), 2);
    expect(r.progress.chatLog.where((e) => e == 'q:q_bad1').length, 1);
  });

  test('bad questions cost patience and silence at zero', () {
    final r = phoneRunner();
    r.ask('q_bad1');
    r.ask('q_bad2');
    expect(r.patience('ali'), 1);
    r.inspect('mat');
    final out = r.ask('q_bad3');
    expect(out.silenced, isTrue);
    expect(r.isSilenced('ali'), isTrue);
    expect(r.progress.silencedCount, 1);
    expect(r.availableQuestions('ali'), isEmpty);
    expect(r.ask('q_good').reply, isEmpty);
  });

  test('new evidence about a silenced suspect reopens at 1', () {
    final r = phoneRunner();
    r
      ..ask('q_bad1')
      ..ask('q_bad2')
      ..inspect('mat')
      ..ask('q_bad3');
    expect(r.isSilenced('ali'), isTrue);
    r.inspect('drawer'); // Nothing new: e_note already came by message.
    expect(r.isSilenced('ali'), isTrue);
    r.solvePuzzle('p_final'); // l_ali is new, and about ali.
    expect(r.isSilenced('ali'), isFalse);
    expect(r.patience('ali'), 1);
    expect(ids(r.availableQuestions('ali')), ['q_good']);
  });

  test('friendly contacts never lose patience', () {
    final r = phoneRunner();
    final out = r.ask('q_pal');
    expect(out.silenced, isFalse);
    expect(out.patienceLeft, isNull);
    expect(r.isSilenced('pal'), isFalse);
  });

  test('messages arrive when their need is met, once, with attachments', () {
    final r = phoneRunner();
    expect(r.chatEntries('pal'), isEmpty);
    r.inspect('mat');
    expect(r.chatEntries('pal'), ['m:m_tip']);
    expect(r.progress.evidence, contains('e_note'));
    r.inspect('mat');
    expect(r.chatEntries('pal'), ['m:m_tip']);
  });

  test('unread counts and markRead', () {
    final r = phoneRunner();
    expect(r.unreadTotal, 0);
    r.inspect('mat');
    expect(r.unread('pal'), 1);
    expect(r.unreadTotal, 1);
    r.markRead('pal');
    expect(r.unreadTotal, 0);
  });

  test('contacts list in setup order', () {
    expect([for (final c in phoneRunner().contacts) c.id], ['pal', 'ali']);
  });

  test('seized phone needs its pin, items give evidence once', () {
    final r = phoneRunner();
    expect(r.seizedPhones, isEmpty);
    r.progress.phonesUnlocked.add('ali_phone');
    expect(r.seizedPhones.single.id, 'ali_phone');
    expect(r.phoneOpen('ali_phone'), isFalse);
    expect(r.openItem('ali_phone', 'i_photo'), isNull);
    expect(r.unlockPin('ali_phone', '0000'), isFalse);
    expect(r.unlockPin('ali_phone', '1234'), isTrue);
    expect(r.openItem('ali_phone', 'i_photo')?.id, 'e_knife');
    expect(r.openItem('ali_phone', 'i_photo'), isNull);
    expect(r.openItem('ali_phone', 'i_chat'), isNull);
    expect(r.progress.openedItems, containsAll(['i_photo', 'i_chat']));
  });

  test('a question can unlock a phone and a contact', () {
    final base = testPhoneCase();
    final c = base.copyWith(
      phone: PhoneSetup(
        contacts: [...base.phone!.contacts, const Contact(id: 'zed', name: 'Zed', kind: ContactKind.friendly, appears: Need(done: {'never'}))],
        questions: [
          ...base.phone!.questions,
          const ChatQuestion(id: 'q_open', contactId: 'pal', text: 'Help?', reply: [Line('Sure.')], unlocksContact: 'zed', unlocksPhone: 'ali_phone'),
        ],
        messages: base.phone!.messages,
        phones: base.phone!.phones,
      ),
    );
    final r = StoryRunner(c, CaseProgress())..advance();
    expect(r.contacts.map((x) => x.id), isNot(contains('zed')));
    r.ask('q_open');
    expect(r.contacts.map((x) => x.id), contains('zed'));
    expect(r.seizedPhones.single.id, 'ali_phone');
  });

  test('check flags a needed clue only obtainable from a bad question', () {
    final base = testPhoneCase();
    final c = base.copyWith(
      evidence: [...base.evidence, const Evidence(id: 'e_chat', name: 'Chat clue', description: 'Only from a rude question.')],
      phone: PhoneSetup(
        contacts: base.phone!.contacts,
        questions: [...base.phone!.questions, const ChatQuestion(id: 'q_rude', contactId: 'ali', text: 'Rude?', bad: true, reply: [Line('Fine.')], gives: ['e_chat'])],
        messages: base.phone!.messages,
        phones: base.phone!.phones,
      ),
      accusation: Accusation(
        killerId: 'mei',
        accepted: {...base.accusation.accepted, AccuseSlot.ghost: {'e_chat'}},
        wrongSuspect: base.accusation.wrongSuspect,
        weakEvidence: base.accusation.weakEvidence,
        confession: base.accusation.confession,
        epilogue: base.accusation.epilogue,
      ),
    );
    final problems = validateCase(c);
    expect(problems.any((p) => p.contains('e_chat') && p.contains('bad')), isTrue, reason: problems.join('\n'));
  });

  test('phone state survives save and load', () {
    final r = phoneRunner();
    r
      ..ask('q_bad1')
      ..inspect('mat');
    final back = StoryRunner(testPhoneCase(), CaseProgress.fromJson(jsonDecode(jsonEncode(r.progress.toJson())))!);
    expect(back.patience('ali'), 2);
    expect(back.chatEntries('pal'), ['m:m_tip']);
    expect(ids(back.availableQuestions('ali')), ['q_good', 'q_bad2', 'q_bad3']);
  });

  group('a contact that closes', () {
    StoryCase nurulCase({List<ChatQuestion> extra = const []}) {
      final base = testPhoneCase();
      return base.copyWith(
        evidence: [
          ...base.evidence,
          const Evidence(id: 'e_nurul_found', name: 'Nurul found', description: 'Nurul is dead.'),
          const Evidence(id: 'e_about_nurul', name: 'About Nurul', description: 'More on Nurul.', about: ['nurul']),
        ],
        phone: PhoneSetup(
          contacts: [...base.phone!.contacts, const Contact(id: 'nurul', name: 'Nurul', kind: ContactKind.suspect, closedBy: Need(done: {'e_nurul_found'}))],
          questions: [
            ...base.phone!.questions,
            const ChatQuestion(id: 'q_found', contactId: 'pal', text: 'Where is Nurul?', reply: [Line('Dead.')], gives: ['e_nurul_found']),
            const ChatQuestion(id: 'q_more', contactId: 'pal', text: 'More?', reply: [Line('Yes.')], gives: ['e_about_nurul']),
            const ChatQuestion(id: 'q_nurul', contactId: 'nurul', text: 'Hello?', reply: [Line('Hi.')]),
            ...extra,
          ],
          messages: base.phone!.messages,
          phones: base.phone!.phones,
        ),
      );
    }

    test('closed contact stays closed', () {
      final r = StoryRunner(nurulCase(), CaseProgress())..advance();
      expect(r.isClosed('nurul'), isFalse);
      expect(ids(r.availableQuestions('nurul')), ['q_nurul']);
      r.ask('q_found');
      expect(r.isClosed('nurul'), isTrue);
      expect(r.availableQuestions('nurul'), isEmpty);
      expect(() => r.ask('q_nurul'), throwsStateError);
      final slips = r.progress.silencedCount;
      r.ask('q_more');
      expect(r.isClosed('nurul'), isTrue);
      expect(r.isSilenced('nurul'), isFalse);
      expect(r.availableQuestions('nurul'), isEmpty);
      expect(r.progress.silencedCount, slips);
      expect(r.isClosed('ali'), isFalse);
    });

    test('a silenced contact who closes is not reopened by new evidence', () {
      final base = nurulCase();
      final c = base.copyWith(
        phone: PhoneSetup(
          contacts: base.phone!.contacts,
          questions: [
            ...base.phone!.questions,
            const ChatQuestion(id: 'n_bad1', contactId: 'nurul', text: 'You did it!', bad: true, reply: [Line('No.')]),
            const ChatQuestion(id: 'n_bad2', contactId: 'nurul', text: 'Confess!', bad: true, reply: [Line('No.')]),
            const ChatQuestion(id: 'n_bad3', contactId: 'nurul', text: 'Liar!', bad: true, reply: [Line('No.')]),
          ],
          messages: base.phone!.messages,
          phones: base.phone!.phones,
        ),
      );
      final r = StoryRunner(c, CaseProgress())..advance();
      r
        ..ask('n_bad1')
        ..ask('n_bad2')
        ..ask('n_bad3');
      expect(r.isSilenced('nurul'), isTrue);
      r.ask('q_found');
      expect(r.isClosed('nurul'), isTrue);
      final count = r.progress.silencedCount;
      final patience = r.patience('nurul');
      r.ask('q_more');
      expect(r.isSilenced('nurul'), isTrue);
      expect(r.patience('nurul'), patience);
      expect(r.progress.silencedCount, count);
      expect(r.isClosed('nurul'), isTrue);
    });

    test('case check refuses a needed clue after close', () {
      expect(validateCase(nurulCase()), isEmpty);
      final bad = nurulCase(extra: const [ChatQuestion(id: 'q_late', contactId: 'nurul', text: 'Note?', need: Need(done: {'e_nurul_found'}), reply: [Line('Here.')], gives: ['e_note'])]);
      final problems = validateCase(bad);
      expect(problems, contains('q_late: needed clue only after nurul closes'));
    });
  });
}
