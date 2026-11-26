import '../../engine/case_data.dart';
import 'unit_901_script.dart';

/// Path B of Unit 9-01: at dinner you stood up for Danish, and Zafran
/// couldn't hurt the boy you trust. These are the lines of Chapter 5B and
/// the path B beats of Chapters 6 and 7.

// ── Chapter 5B: The Free Lawyer ─────────────────────────────────────────

const List<Line> u9Ch5bOpen = [
  Line('Thursday morning. Your phone rings with a number you don\'t know.'),
  Line('Cik Anis Raihana? Rajan Pillai, of Pillai & Co. I\'ll be representing you. Pro bono.', speaker: 'rajan'),
  Line('Encik Rajan Pillai. The one from the news. The one who doesn\'t lose.'),
  Line('Pro bono? Why? Who asked you to?', speaker: 'anis'),
  Line('A client of the firm, who cares what happens to you. That\'s all I can say. Now listen carefully: say nothing to anyone.', speaker: 'rajan'),
];

const List<Line> u9Ch5bRajan = [
  Line('That afternoon he comes to Kenanga himself, in a grey suit, with a clerk carrying a thick file.'),
  Line('He takes you through the case against you, point by point, and for the first time since Friday it sounds like something a person could fight.'),
  Line('While he talks, you read the label on the clerk\'s file upside down. It isn\'t your name. It\'s in some kind of office shorthand.'),
];

const List<Line> u9Ch5bRetainer = [
  Line('ZI Ventures. Z. Idris.', speaker: 'anis'),
  Line('Zafran\'s little side company. He told you about it once, over kopi: a few flats he rents out, a bit of consulting.'),
  Line('Zafran is paying for my lawyer. And he didn\'t tell me. Why wouldn\'t he tell me?', speaker: 'anis'),
];

const List<Line> u9Ch5bGuard = [
  Line('Uncle Teoh is on duty at the guardhouse. When you ask, he gets out the parcel book without a word.'),
];

const List<Line> u9Ch5bCourier = [
  Line('Wednesday morning. A courier from Pillai & Co. to 9-07, signed for by Zafran. A day before Encik Rajan ever called you.', speaker: 'anis'),
  Line('He hired him the morning after our dinner. The morning after I told him Danish was innocent.', speaker: 'anis'),
  Line('That is a good man doing a kind thing. Isn\'t it?', speaker: 'anis'),
];

const List<Line> u9Ch5bNight = [
  Line('That night you lie awake doing sums. Encik Rajan\'s fee would be more than you earn in a year.'),
  Line('Just after one, footsteps in the corridor. Slow. Coming from the lift end.'),
];

const List<Line> u9Ch5bCard = [
  Line('The footsteps stop outside your door.'),
  Line('Something slides under it. Then the footsteps go back the way they came.'),
  Line('A card, on thick cream paper. "PILLAI & CO. Say nothing to anyone." No stamp. Nobody posted it.'),
  Line('The courier came in the morning. So who brought this up at one o\'clock at night?', speaker: 'anis'),
];

const List<Line> u9Ch5bErrand = [
  Line('Friday. A message from Zafran: "In with Rajan about your case. Can you bring my laptop down from the car? The case notes are on it. Hand\'s useless today. Keys are with the guard."'),
  Line('B2. Lot 121, opposite yours. A grey Honda, with a dashcam on the windscreen.'),
  Line('The car opposite lot 117. The little red light that was blinking the night he cut my brakes.', speaker: 'anis'),
];

const List<Line> u9Ch5bAfter = [
  Line('You hand Zafran his laptop in the lobby. He squeezes your shoulder. "Rajan says it\'s going well. Don\'t worry about a thing."'),
  Line('That night Danish copies the card onto his laptop. You watch it together on his bedroom floor.'),
  Line('10:50 pm: Hairul at your car, on his back, a wrench in his hand. 11:29 pm: the driver\'s door opens. Zafran gets out and follows him to the stairs.'),
  Line('Kak. He saw Hairul cut your brakes. And he never told anyone. He went upstairs.', speaker: 'danish'),
  Line('And then he paid for my lawyer.', speaker: 'anis'),
  Line('The next morning, you put the card back in his glovebox, exactly where it was.'),
];

// ── Chapter 6, path B ───────────────────────────────────────────────────

const List<Line> u9Ch6bDanish = [
  Line('Danish knocks with his laptop under his arm and two cans of Milo.'),
  Line('I\'ve been looking for the other cars on Hairul\'s list. All night. Mudah keeps old listings forever, if you know how to ask.', speaker: 'danish'),
  Line('You trusted me when nobody else did, kak. So.', speaker: 'danish'),
];

const List<Line> u9Ch6bNote = [
  Line('Neat capitals. The same as the sticky note on your screen.'),
  Line('He isn\'t warning me. He\'s asking me to stop.', speaker: 'anis'),
  Line('He thinks a free lawyer and a kind note make it fine. I\'m on bail for something he did.', speaker: 'anis'),
];

// ── Ending, path B ──────────────────────────────────────────────────────

const List<Line> u9ConfessionB = [
  Line('Encik Rajan hears the name ZI Ventures read out, and closes his file very quietly.'),
  Line('Zafran doesn\'t look at Inspector Tan. He looks at you.'),
  Line("I paid for the best lawyer in KL. You'd have walked. I wasn't going to prison for a man who tried to kill you.", speaker: 'zafran'),
  Line('You were never going to be charged, Anis. I made sure. Why couldn\'t you just stop?', speaker: 'zafran'),
  Line('He means every word. He loved you enough to kill for you, and to pay for you. Not enough to stand up and say so.'),
  ...u9MiraConfesses,
  Line('Danish is waiting on the steps outside the station. He doesn\'t say anything. He just hands you a can of Milo.'),
];
