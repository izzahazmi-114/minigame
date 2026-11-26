import '../../engine/case_data.dart';

/// The lines of Dead Air. The shows are warm and chatty; the scenes off air
/// are quieter and tense. Jai is kind in every one of them.

// ── Chapter 1: On Air ──────────────────────────────────────────────────────

const List<Line> daCh1Open = [
  Line('Gelombang 89.1 FM. Third floor of an old office block in Section 13, Petaling Jaya. The LRT slides past the window every few minutes, until midnight.'),
  Line('Eleven forty-five. Fifteen minutes to Lepak Tengah Malam.', speaker: 'rina'),
  Line('Rina! Teh tarik on your desk, kurang manis. Board\'s cold, though. Your turn tonight.', speaker: 'jai'),
];

const List<Line> daCh1Live = [
  Line('The red light comes on. ON AIR.'),
  Line('Selamat tengah malam, PJ. This is Rina, and this is Lepak Tengah Malam. Three hours of your songs, your stories, and whatever\'s keeping you up.', speaker: 'rina'),
  Line('Three lines already blinking, boss. Taxi, nurse, student. Who first?', speaker: 'jai'),
];

const List<ChoiceOption> daCh1Callers = [
  ChoiceOption('The taxi driver.', flag: 'd_taxi', reply: [Line('Rina! Uncle Rahman, outside Paradigm. Quiet night. Not like last week, ah. The concert crowd, trains running till two, everybody wanting a taxi after.', speaker: 'caller')]),
  ChoiceOption('The nurse.', flag: 'd_nurse', reply: [Line('Hi Rina, Priya, on nights at the Assunta. Can you play something to keep Ward 3 awake? And say hi to Uncle Rahman, he drove me home last Friday when the trains ran late.', speaker: 'caller')]),
  ChoiceOption('The student.', flag: 'd_student', reply: [Line('Rina, it\'s Farid, SS2. Exam at nine. Last week I studied on the LRT till two, they ran it late for the concert. Tonight, no trains, no excuse.', speaker: 'caller')]),
];

const List<Line> daCh1Late = [
  Line('Requests. Dediks. A man in Kelana Jaya who wants to apologise to his wife on air.'),
  Line('Half past one comes and goes. Kak Liza from SS2 always calls at half past one. Two years of Fridays.', speaker: 'rina'),
  Line('No Kak Liza tonight?', speaker: 'rina'),
  Line('She\'s asleep, lah. Even Kak Liza needs a night off. Next song?', speaker: 'jai'),
];

const List<Line> daCh1Call = [
  Line('Ten past two. Line one lights. The screen says KAK LIZA (SS2).'),
  Line('There she is. Kak Liza, you\'re on Lepak Tengah Malam.', speaker: 'rina'),
  Line('Static. Rain. Somewhere far off, two soft notes.'),
  Line('Rina… he\'s here.', speaker: 'liza'),
  Line('A long silence. Then the line drops.'),
  Line('Kak Liza? Kak Liza!', speaker: 'rina'),
  Line('You play a song with shaking hands. You call 999. Jai comes through from the booth and holds your hand while you wait.'),
];

const List<Line> daCh1Dawn = [
  Line('Six in the morning. The building is grey and empty. A woman in a dark blazer is standing at the studio door.'),
  Line('Cik Rina Halim? Inspector Kavitha Raj, PJ district. I\'m sorry. Norliza Kamal was found in her flat an hour ago. She\'s dead.', speaker: 'kavitha'),
];

// ── Chapter 2: The Prank ───────────────────────────────────────────────────

const List<Line> daCh2Open = [
  Line('She hit her head on the kitchen counter. Pushed, we think. Her ex-husband, Shahrul, has been turning up at her door for months. He was there the Friday before, hammering. We have him in custody.', speaker: 'kavitha'),
  Line('And the call tells us when. Ten past two, when your producer says he\'d been in the edit suite since half ten and on air with you since midnight. Thank you for keeping it.', speaker: 'kavitha'),
  Line('A woman dies on our show and the ratings double overnight. Rina, look at me. Did you set this up?', speaker: 'hasnah'),
  Line('Puan Hasnah. She was our listener. She was my friend.', speaker: 'rina'),
  Line('Leave her, Puan. I\'ll clean up the call audio for the police, Rina. You shouldn\'t have to hear it again.', speaker: 'jai'),
  Line('I want to hear it again.', speaker: 'rina'),
];

const List<Line> daCh2Tagged = [
  Line('Rain, a voice, two notes and a rumble, a knock, the line going dead. Forty-one seconds.'),
  Line('Kak Liza\'s sister, Aina, has the keys to her flat. She says you can come.', speaker: 'rina'),
];

const List<Line> daCh2Flat = [
  Line('SS2. A fourth-floor flat over Taman Paramount LRT station. Police tape on the door, and a girl of twenty-four sitting on the stairs.'),
  Line('You\'re Rina. She talked about you like you were a cousin. I fought with her on Friday. About money. That was the last thing I said to her.', speaker: 'aina'),
];

const List<Line> daCh2Balcony = [
  Line('The radio on her kitchen shelf is still tuned to 89.1.'),
  Line('The call had rain all over it. Her laundry is still out, and it\'s dry as paper.', speaker: 'rina'),
];

const List<Line> daCh2Show = [
  Line('Saturday night. The ON AIR light. Every line is blinking, and they all want to talk about her.'),
  Line('Rina, the police say it was the ex. My cousin says it was all a stunt. Which is it?', speaker: 'caller'),
];

const List<ChoiceOption> daCh2Choice = [
  ChoiceOption('"Kak Liza wasn\'t a prank. She was one of us."', flag: 'air_liza_2', reply: [Line('Every line lights at once. Puan Hasnah\'s face, through the glass, is not happy.')]),
  ChoiceOption('"Let the police do their job."', flag: 'air_police_2', reply: [Line('The lines calm down. Jai gives you a thumbs up through the glass.')]),
  ChoiceOption('"Jai, take the next one?"', flag: 'air_jai_2', reply: [Line('Course. Breathe, Rina. I\'ve got the calls tonight.', speaker: 'jai')]),
];

// ── Chapter 3: Kak Liza ────────────────────────────────────────────────────

const List<Line> daCh3Open = [
  Line('Monday. Kak Liza did the station\'s accounts from home, two days a week. Her desk in the office is exactly as she left it.'),
  Line('The police have her laptop. They didn\'t take the contest files.', speaker: 'rina'),
];

const List<Line> daCh3Fraud = [
  Line('A year of listener contests. Three of the winners share one family name, and every one of them was paid into the same few accounts.'),
  Line('Kak Liza found this. One page of her accounts folder is missing.', speaker: 'rina'),
];

const List<Line> daCh3ShowOpen = [
  Line('Monday night. Jai has the call screen. Line two lights: AINA.'),
];

const List<Line> daCh3Aina = [
  Line('I\'m only calling because she would have. Rina, I didn\'t hurt her. I was on a night shift at Ampang Hospital. They\'ve got me on the ward cameras all night.', speaker: 'aina'),
];

const List<ChoiceOption> daCh3AinaReplies = [
  ChoiceOption('"I believe you, Aina."', flag: 'aina_trusted', reply: [Line('Thank you. I\'ll send you my roster. Show anyone who asks.', speaker: 'aina')]),
  ChoiceOption('"Send me something that proves it."', flag: 'aina_doubted', reply: [Line('Fine. My roster. You\'d have asked, she would have too.', speaker: 'aina')]),
];

const List<Line> daCh3Stop = [
  Line('Your phone lights on the desk, face up. A message, from Kak Liza\'s number.'),
  Line('Four letters. "stop".'),
  Line('Through the glass, Jai is alone in the booth, bent over the call screen.'),
];

const List<Line> daCh3Kavitha = [
  Line('Rina, a dead woman\'s phone does not send messages. Somebody has it. We\'ve asked the telco for the records. They take two weeks.', speaker: 'kavitha'),
  Line('Back on air in ten. The listeners heard the gap.', speaker: 'jai'),
];

const List<Line> daCh3Show = [
  Line('Rina, is it true? Someone on WhatsApp says you got a message from her phone.', speaker: 'caller'),
];

const List<ChoiceOption> daCh3Choice = [
  ChoiceOption('"I did. Whoever has her phone: I\'m not stopping."', flag: 'air_liza_3', reply: [Line('Puan Hasnah is on the studio phone before the song ends.')]),
  ChoiceOption('"The police are on it. That\'s all I can say."', flag: 'air_police_3', reply: [Line('A quiet night after that. Too quiet.')]),
  ChoiceOption('"Jai, can you take it from here?"', flag: 'air_jai_3', reply: [Line('Got you. Go and sit down, Rina. I\'ll do the last hour.', speaker: 'jai')]),
];

const List<Line> daCh3After = [
  Line('Three in the morning. Jai drives you home, like always. He doesn\'t put the radio on.'),
];

// ── Chapter 4: The Last Train ──────────────────────────────────────────────

const List<Line> daCh4Open = [
  Line('Wednesday night. Aina lets you back into the flat. You stand on the balcony, the way Kak Liza must have stood a thousand times.'),
  Line('A train pulls into Taman Paramount below. The doors open, and the platform plays two soft notes.'),
  Line('That\'s it. That\'s the chime on the call. She was right here, by the door, when she called.', speaker: 'rina'),
  Line('Then why does everybody keep telling me it rained?', speaker: 'aina'),
];

const List<Line> daCh4Records = [
  Line('You lay it all out on Kak Liza\'s table: the call, the timetable, the weather, what the neighbour said.'),
];

const List<Line> daCh4Reveal = [
  Line('No trains after midnight. No rain all night. No banging on the door.'),
  Line('The call was real. That was her voice, and her door, and her station. But it wasn\'t Friday night.', speaker: 'rina'),
  Line('The only night this month with rain, late trains, and Shahrul at her door is the Friday before.', speaker: 'rina'),
  Line('Then who played it to you a week later?', speaker: 'aina'),
];

const List<Line> daCh4Notebook = [
  Line('Aina opens Kak Liza\'s requests notebook to the last page, dated this Friday. Not a song. A line of letters that don\'t make words.'),
  Line('Our old code. She wanted to tell you something on air.', speaker: 'aina'),
];

const List<Line> daCh4Code = [
  Line('"Ask Rina about the contests." She was going to say it on your show.'),
  Line('She used the same four digits for everything, you know. Phone, laptop, the lot. The year she made the code up for me. 2010.', speaker: 'aina'),
];

const List<Line> daCh4Show = [
  Line('Wednesday\'s show. Jai has the call screen and a worried face.'),
  Line('We play it safe tonight, okay? Songs, dediks, no Kak Liza. Hasnah\'s watching every word.', speaker: 'jai'),
  Line('Line three is blinking. The screen says: AZMAN, LRT DEPOT, SUBANG.'),
];

const List<ChoiceOption> daCh4Choice = [
  ChoiceOption('"Okay. Songs only."', flag: 'air_jai_4', reply: [Line('Good. Next up, Siti Nurhaliza.', speaker: 'jai')]),
  ChoiceOption('"Put the depot call through."', flag: 'air_liza_4', reply: [
    Line('Rina, I work the night shift at the depot. You keep saying trains. Last Friday we ran late till two, for the concert. This Friday, last train out at 11:58. I sent you the board.', speaker: 'caller'),
    Line('Through the glass, Jai has stopped moving.'),
  ]),
];

// ── Chapter 5: Screened ────────────────────────────────────────────────────

const List<Line> daCh5Open = [
  Line('Thursday, half past three in the morning. Jai has gone home. The building ticks and hums.'),
  Line('The logger keeps thirty days. But it only keeps what nobody deletes.', speaker: 'rina'),
  Line('The old grey drive on the floor is still humming. "SUNDAY MIRROR." It copies the logger every Sunday.', speaker: 'rina'),
];

const List<Line> daCh5Screened = [
  Line('Last Friday, 1:52 am. A call from Kak Liza\'s number on the screening line. Three minutes forty-one. Never aired.'),
  Line('Deleted from the logger on Saturday morning, by user JAI. Still on the mirror.'),
  Line('Every call comes to the booth first. Jai screens them.', speaker: 'rina'),
];

const List<Line> daCh5Voice = [
  Line('The same rain. The same chime. The same "Rina… he\'s here." Then, where your call went dead, this one keeps going.'),
  Line('Kak Liza, breathe. I\'m here.', speaker: 'jai'),
  Line('His voice. Gentle. Kind. Exactly the way he talks to you.'),
];

const List<Line> daCh5Mat = [
  Line('Cik Rina? So late! You gave me a fright on the stairs.', speaker: 'mat'),
  Line('Pak Mat, can I see your book? Last Friday, and this one.', speaker: 'rina'),
  Line('Of course. Everybody signs. Even Encik Jai, even when he\'s in a hurry.', speaker: 'mat'),
];

const List<Line> daCh5Roof = [
  Line('He told the police he was in the edit suite from half ten. He signed in at 11:38.', speaker: 'rina'),
  Line('If he had her phone, he wouldn\'t take it home. He\'d keep it somewhere nobody goes.', speaker: 'rina'),
  Line('The door to the roof sticks, then gives.'),
];

const List<Line> daCh5Phone = [
  Line('Her phone. 2010 opens it.'),
  Line('Friday, 2:10 am: a call to the request line, 41 seconds. Exactly as long as the call you heard. Monday: one message sent. "stop".'),
  Line('It was here all along, on the roof of the station, forty metres above your desk.', speaker: 'rina'),
];

const List<Line> daCh5Show = [
  Line('You go back down. You sit in the studio until the sun comes up. Tonight is Thursday\'s show, and Jai will be in the booth.'),
  Line('You look terrible. Let me take the mic tonight. You just sit with me. Please.', speaker: 'jai'),
];

const List<ChoiceOption> daCh5Choice = [
  ChoiceOption('Jai, you take the mic tonight.', flag: 'jai_mic', reply: [Line('Thank you. Go home after, okay? I\'ll drive you.', speaker: 'jai')]),
  ChoiceOption('No. I\'ll do it.', flag: 'rina_mic', reply: [Line('Okay. Okay. I\'m right here if you need me.', speaker: 'jai')]),
];

// ── Chapter 6: Dead Air ────────────────────────────────────────────────────

const List<Line> daCh6OpenJai = [
  Line('Friday, a week to the minute. Jai opens the show, warm as ever. "Selamat tengah malam, PJ. Here\'s Rina."'),
  Line('He slides the fader across to you and smiles through the glass.'),
];

const List<Line> daCh6OpenRina = [
  Line('Friday, a week to the minute. You open the show yourself. Jai sits in the booth with his hands flat on the desk.'),
];

const List<Line> daCh6AllWeek = [Line('You let me take the calls. All week.', speaker: 'jai')];

const List<Line> daCh6Listeners = [Line('Every line is lit before you\'ve said a word. They\'ve been listening to you defend her all week.')];

const List<Line> daCh6Tell = [
  Line('Inspector Kavitha is in her car outside, listening. Downstairs, Pak Mat has turned his little radio up.'),
  Line('PJ, a week ago Kak Liza called this show. Tonight I\'m going to tell you what really happened to her.', speaker: 'rina'),
];

const List<ChoiceOption> daCh6Last = [
  ChoiceOption('"First, I want you to remember her."', flag: 'air_liza', reply: [Line('You tell them about the birthday dediks and the laugh and the mug. The lines stay lit.')]),
  ChoiceOption('"The police have been on this from the start."', flag: 'air_police', reply: [Line('Outside, in her car, Kavitha turns the volume up.')]),
  ChoiceOption('"Jai, stay on the line with me."', flag: 'air_jai', reply: [Line('Always.', speaker: 'jai')]),
];

const List<Line> daCh6Before = [Line('You look through the glass at the person who brings you teh tarik every night.')];

// ── The accusation ─────────────────────────────────────────────────────────

const Map<String, List<Line>> daWrong = {
  'shahrul': [Line('I was a bad husband. I was never a killer. Ask anybody what I did the Friday before, and then ask them about this one.', speaker: 'shahrul')],
  'aina': [Line('She was my sister. I was on a ward in Ampang all night, Rina. You know that.', speaker: 'aina')],
  'hasnah': [Line('A sale and some ratings don\'t make me a murderer. Get off my air.', speaker: 'hasnah')],
};

const List<Line> daWeak = [Line('That won\'t hold up, Rina.', speaker: 'kavitha')];

const List<Line> daConfessionJai = [
  Line('You slide the fader across to the booth. Jai\'s mic goes live. For a long moment, PJ hears only him breathing.'),
  Line('She found the contest money. My cousins\' accounts. She gave me till Monday.', speaker: 'jai'),
  Line('I went to talk to her. Just talk. She wouldn\'t listen and I pushed her, and she fell.', speaker: 'jai'),
  Line('I\'ve done three thousand nights in that booth. She was going to take all of them.', speaker: 'jai'),
  Line('He takes his headphones off, folds them, and puts them on the desk. The blue lights of Kavitha\'s car turn into the car park.'),
];

const List<Line> daConfessionRina = [
  Line('You keep the mic. The talkback light comes on in the booth: only you can hear him.'),
  Line('I kept her call because she sounded so frightened. I thought I\'d never use it.', speaker: 'jai'),
  Line('She gave me till Monday. Then she wouldn\'t stop talking, and I pushed her, and she didn\'t get up.', speaker: 'jai'),
  Line('You were never supposed to be the one who worked it out.', speaker: 'jai'),
  Line('He switches off the booth light and sits in the dark until Kavitha opens the door.'),
];

const List<Line> _epilogueEnd = [
  Line('A week later, Aina comes to the station with Kak Liza\'s last request, written out properly this time. You play it at half past one.'),
  Line('Puan Hasnah doesn\'t sell. The show stays.'),
  Line('This is Lepak Tengah Malam. I\'m still here.', speaker: 'rina'),
];

const List<Line> daEpilogue = [
  Line('Shahrul is released. He sends you a message: one word, "thank you".'),
  ..._epilogueEnd,
];

const List<Line> daEpilogueListeners = [
  Line('For a whole night, the lines don\'t stop. Taxi drivers, nurses, students: everyone who ever heard Kak Liza laugh wants to tell you about it.'),
  ..._epilogueEnd,
];

const List<Line> daEpiloguePolice = [
  Line('Inspector Kavitha calls the next day. "You kept it calm, Cik Rina. Thank you." A pause. "And you were right."'),
  ..._epilogueEnd,
];

const List<Line> daBadEnding = [
  Line('Shahrul Azmi is charged with the murder of Norliza Kamal.'),
  Line('Puan Hasnah cancels Lepak Tengah Malam the same week. "It\'s not personal, Rina."'),
  Line('Months later, you\'re on the breakfast show, reading the traffic.'),
  Line('At a quarter to seven, a teh tarik appears on your desk, kurang manis. Jai smiles at you through the glass.'),
];
