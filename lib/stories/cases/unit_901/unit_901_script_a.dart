import '../../engine/case_data.dart';
import 'unit_901_script.dart';

/// Path A of Unit 9-01: at dinner you blamed Danish, and Zafran made it
/// true. These are the lines of Chapter 5A and the path A beats of
/// Chapters 6 and 7.

// ── Chapter 5A: The Boy Next Door ───────────────────────────────────────

const List<Line> u9Ch5aOpen = [
  Line('Thursday morning. Police on Floor 9 again. The door of 9-03 stands open, and two officers are carrying out a laptop and a headset.'),
  Line('Danish comes out between two more, his hood down for once. He looks at you as he passes. He doesn\'t say anything. He doesn\'t have to.'),
  Line('The residents\' group already knows: a grey hoodie, wrapped round something heavy, found in the bin room at dawn.'),
  Line('I said his name. At dinner. I said his name out loud.', speaker: 'anis'),
];

const List<Line> u9Ch5aTan = [
  Line('Inspector Tan calls you to the station. He puts two things on the table.'),
  Line('An anonymous tip, sent Wednesday morning. And this clip from Danish\'s Friday stream. His chair, empty, at 11:40 pm.', speaker: 'tan'),
  Line('Danish deleted that stream. So who had a copy to send me?', speaker: 'anis'),
  Line('That is a fair question. I have the clip. Tell me what\'s wrong with it.', speaker: 'tan'),
];

const List<Line> u9Ch5aClipDone = [
  Line('It isn\'t Friday. It\'s the Friday before, looped. Danish was in that chair the whole night.', speaker: 'anis'),
  Line('Then somebody made this clip, and sent it to me, and wanted me to believe it.', speaker: 'tan'),
  Line('He turns the tip round. At the bottom, small and grey: "Sent 9:14 am via MERANTI-5G."'),
  Line('That\'s our office Wi-Fi.', speaker: 'anis'),
];

const List<Line> u9Ch5aWifi = [
  Line('MBP-ZI. Logged on before anyone else was in.', speaker: 'anis'),
  Line('You stare at the letters for a long time. Z. I.'),
  Line('No. Lots of people have MacBooks. Lots of people come in early.', speaker: 'anis'),
  Line('But not many of them were at dinner with you on Tuesday night.'),
];

const List<Line> u9Ch5aBins = [
  Line('Back at Kenanga. The guard lets you through to the bin room. The tape is still across the third bin.'),
  Line('If Danish didn\'t put it there, somebody walked down here with his hoodie in their hands.', speaker: 'anis'),
];

const List<Line> u9Ch5aNight = [
  Line('That night you can\'t sleep. Danish is in a cell because of something you said.'),
  Line('Just after one, footsteps in the corridor. Slow. Coming from the lift end.'),
];

const List<Line> u9Ch5aCard = [
  Line('The footsteps stop outside your door.'),
  Line('Something slides under it. Then the footsteps go back the way they came.'),
  Line('A sympathy card. Lilies on the front. Inside, in neat capitals: "THINKING OF YOU. IT\'S NEARLY OVER. — Z"'),
  Line('Nearly over. For who?', speaker: 'anis'),
];

const List<Line> u9Ch5aClose = [
  Line('Friday. You take it all to Inspector Tan: the looped clip, the office Wi-Fi, the hoodie wiped from the inside.'),
  Line('He reads it twice. Then he picks up the phone.'),
  Line('That night, Danish is released. His mother takes him home to Seremban for the weekend. He doesn\'t look at you.'),
  Line("Then somebody planted it. And the evidence against you hasn't gone anywhere, Anis.", speaker: 'tan'),
  Line('The charge date stands. Monday.', speaker: 'tan'),
];

// ── Chapter 6, path A ───────────────────────────────────────────────────

const List<Line> u9Ch6aDanish = [
  Line('Danish is back by Saturday afternoon. He knocks on your door with his laptop under his arm.'),
  Line('They told me you got me out. The clip thing. The Wi-Fi.', speaker: 'danish'),
  Line('I\'m the reason you were in there.', speaker: 'anis'),
  Line('Yeah. But you\'re also the reason I\'m not. So. Do you want help or not?', speaker: 'danish'),
];

const List<Line> u9Ch6aDashcam = [
  Line('The car opposite lot 117 is a grey Honda. You know that car. You\'ve been driven home in it.'),
  Line('Zafran\'s car. With a dashcam that was recording the night Hairul cut your brakes.', speaker: 'anis'),
  Line('If you can get it open, I can copy the card. Two minutes. He\'ll never know.', speaker: 'danish'),
  Line('At six, Zafran knocks with a bag of groceries. "You\'re not eating alone tonight. I\'ll cook."'),
  Line('Be useful and grab my phone charger from the car? Glovebox.', speaker: 'zafran'),
  Line('He tosses you his keys, and starts chopping onions in your kitchen. Danish is waiting in the stairwell.'),
];

const List<Line> u9Ch6aCopied = [
  Line('Danish copies the card onto his laptop in the stairwell, and you put it back exactly where it was. Upstairs, Zafran is humming over the stove.'),
  Line('Later, a message from Danish: "Kak. Watch 10:50 pm and 11:29. Then sit down."'),
  Line('10:50 pm: Hairul at your car, on his back, a wrench in his hand. 11:29 pm: the driver\'s door opens. Zafran gets out and follows him to the stairs.'),
];

const List<Line> u9Ch6aNote = [
  Line('Neat capitals. The same as the sticky note on your screen, the same as the sympathy card.'),
  Line('He knows I\'m still digging. And he still wants me to blame Danish.', speaker: 'anis'),
];

// ── Ending, path A ──────────────────────────────────────────────────────

const List<Line> u9ConfessionA = [
  Line('Zafran doesn\'t look at Inspector Tan. He looks at you.'),
  Line('I did it for you. He was going to kill you. I\'d do it again. Danish was… a means.', speaker: 'zafran'),
  Line('You said his name, Anis. I only did what you\'d already decided.', speaker: 'zafran'),
  ...u9MiraConfesses,
  Line('The charge against Danish is withdrawn for good that afternoon.'),
  Line('Danish. I\'m sorry. For what I said at dinner.', speaker: 'anis'),
  Line('You got me out, though.', speaker: 'danish'),
];
