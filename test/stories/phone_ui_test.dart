import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minigame/stories/engine/case_data.dart';
import 'package:minigame/stories/engine/case_progress.dart';
import 'package:minigame/stories/engine/phone_data.dart';
import 'package:minigame/stories/engine/story_runner.dart';
import 'package:minigame/stories/ui/case_screen.dart';
import 'package:minigame/stories/ui/phone/chat_screen.dart';
import 'package:minigame/stories/ui/phone/phone_screen.dart';
import 'package:minigame/stories/ui/phone/seized_phone_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

StoryRunner exploring() => StoryRunner(testPhoneCase(), CaseProgress())..advance();

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('phone button only for cases with a phone', (tester) async {
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: StoryRunner(testCase(), CaseProgress()..step = 1))));
    await settle(tester);
    expect(find.byKey(const Key('phone_button')), findsNothing);
    await tester.pumpWidget(MaterialApp(home: CaseScreen(key: UniqueKey(), runner: exploring())));
    await settle(tester);
    expect(find.byKey(const Key('phone_button')), findsOneWidget);
  });

  testWidgets('chat asks a question and shows the reply', (tester) async {
    final r = exploring();
    await tester.pumpWidget(MaterialApp(home: ChatScreen(runner: r, contactId: 'ali')));
    await settle(tester);
    expect(find.byKey(const Key('patience')), findsOneWidget);
    await tester.tap(find.byKey(const Key('ask_q_bad1')));
    await settle(tester);
    expect(find.text('You did it!'), findsOneWidget);
    expect(find.text('How dare you.'), findsOneWidget);
    expect(find.byKey(const Key('ask_q_bad1')), findsNothing);
    expect(r.patience('ali'), 2);
  });

  testWidgets('silenced chat shows history and no questions', (tester) async {
    final r = exploring();
    r
      ..ask('q_bad1')
      ..ask('q_bad2')
      ..inspect('mat')
      ..ask('q_bad3');
    await tester.pumpWidget(MaterialApp(home: ChatScreen(runner: r, contactId: 'ali')));
    await settle(tester);
    expect(find.text('Talk to my lawyer, Inspector.'), findsOneWidget);
    expect(find.text('Confess!'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('ask_')), findsNothing);
  });

  testWidgets('silenced line is per case', (tester) async {
    final r = StoryRunner(testPhoneCase().copyWith(silencedLine: 'Talk to my lawyer, Anis.'), CaseProgress())..advance();
    r
      ..ask('q_bad1')
      ..ask('q_bad2')
      ..inspect('mat')
      ..ask('q_bad3');
    await tester.pumpWidget(MaterialApp(home: ChatScreen(runner: r, contactId: 'ali')));
    await settle(tester);
    expect(find.text('Talk to my lawyer, Anis.'), findsOneWidget);
    expect(find.text('Talk to my lawyer, Inspector.'), findsNothing);
  });

  testWidgets('chat shows ended footer', (tester) async {
    final base = testPhoneCase();
    final c = base.copyWith(
      phone: PhoneSetup(
        contacts: [...base.phone!.contacts, const Contact(id: 'nurul', name: 'Nurul', kind: ContactKind.suspect, closedBy: Need(done: {'e_key'}))],
        questions: [...base.phone!.questions, const ChatQuestion(id: 'q_nurul', contactId: 'nurul', text: 'Hello?', reply: [Line('Hi.')])],
        messages: base.phone!.messages,
        phones: base.phone!.phones,
      ),
    );
    final r = StoryRunner(c, CaseProgress())..advance();
    r.inspect('mat');
    expect(r.isClosed('nurul'), isTrue);
    await tester.pumpWidget(MaterialApp(home: ChatScreen(runner: r, contactId: 'nurul')));
    await settle(tester);
    expect(find.byKey(const Key('chat_closed')), findsOneWidget);
    expect(find.text('This chat has ended.'), findsOneWidget);
    expect(find.byKey(const Key('patience')), findsNothing);
    expect(find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('ask_')), findsNothing);
  });

  testWidgets('message during a puzzle shows in the badge after', (tester) async {
    final r = exploring();
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: r)));
    await settle(tester);
    final nav = Navigator.of(tester.element(find.byType(CaseScreen)));
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('a puzzle'))));
    await settle(tester);
    r.inspect('mat');
    await settle(tester);
    nav.pop();
    await settle(tester);
    expect(find.descendant(of: find.byKey(const Key('phone_badge')), matching: find.text('1')), findsOneWidget);
  });

  testWidgets('a new message pops a toast on the case screen', (tester) async {
    final r = exploring();
    await tester.pumpWidget(MaterialApp(home: CaseScreen(runner: r)));
    await settle(tester);
    r.inspect('mat');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('New message from Pal'), findsOneWidget);
  });

  testWidgets('seized phone pin then item gives evidence', (tester) async {
    final r = exploring();
    r.progress.phonesUnlocked.add('ali_phone');
    await tester.pumpWidget(MaterialApp(home: SeizedPhoneScreen(runner: r, phoneId: 'ali_phone')));
    await settle(tester);
    expect(find.byKey(const Key('item_i_photo')), findsNothing);
    for (final d in '1234'.split('')) {
      await tester.tap(find.byKey(Key('pin_$d')));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await settle(tester);
    await tester.tap(find.byKey(const Key('app_gallery')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('item_i_photo')));
    await settle(tester);
    expect(find.textContaining('Added to notebook'), findsOneWidget);
    expect(r.progress.evidence, contains('e_knife'));
  });

  testWidgets('photos app lists found evidence', (tester) async {
    final r = exploring()..inspect('mat');
    await tester.pumpWidget(MaterialApp(home: PhoneScreen(runner: r)));
    await settle(tester);
    await tester.tap(find.byKey(const Key('app_photos')));
    await settle(tester);
    expect(find.text('Brass key'), findsOneWidget);
  });

  testWidgets('chats list shows contacts with unread badges', (tester) async {
    final r = exploring()..inspect('mat');
    await tester.pumpWidget(MaterialApp(home: PhoneScreen(runner: r)));
    await settle(tester);
    await tester.tap(find.byKey(const Key('app_chats')));
    await settle(tester);
    expect(find.byKey(const Key('contact_pal')), findsOneWidget);
    expect(find.byKey(const Key('contact_ali')), findsOneWidget);
    await tester.tap(find.byKey(const Key('contact_pal')));
    await settle(tester);
    expect(find.text('Check the drawer.'), findsOneWidget);
    expect(r.unread('pal'), 0);
  });

  for (final (name, size) in [('small phone', const Size(360, 640)), ('phone', const Size(390, 844)), ('tablet', const Size(820, 1180))]) {
    testWidgets('phone screens fit a $name', (tester) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
      addTearDown(tester.view.reset);
      final r = exploring()..progress.phonesUnlocked.add('ali_phone');
      r.unlockPin('ali_phone', '1234');
      for (final w in <Widget>[PhoneScreen(runner: r), ChatScreen(runner: r, contactId: 'ali'), SeizedPhoneScreen(runner: r, phoneId: 'ali_phone')]) {
        await tester.pumpWidget(MaterialApp(home: w));
        await settle(tester);
        expect(tester.takeException(), isNull, reason: '${w.runtimeType} on $name');
      }
    });
  }
}
