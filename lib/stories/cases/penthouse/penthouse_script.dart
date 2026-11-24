import '../../engine/case_data.dart';

/// The words of The Penthouse Fall. Speakers: 'meiling' is you; suspects
/// are ryan, sofia, kamal, priya, faiz; 'aisyah' and 'wong' help; null is
/// narration.

// ── Chapter 1: The Balcony ──────────────────────────────────────────────

const List<Line> pfCh1Open = [
  Line('Kuala Lumpur, 12:20 am. Menara Seri, thirtieth floor. The party music has stopped, but nobody has gone home.'),
  Line('At 11:58 every light in the penthouse went out for ten seconds. When they came back on, Danial Hakim, founder of PayLah, had gone over the balcony.'),
  Line('The duty officer has already written one word in his notebook: suicide.'),
  Line('Inspector? I called you. I\'m Aisyah, his sister. Danial was terrified of heights. He would never, ever go near that rail.', speaker: 'aisyah'),
  Line('Then let\'s find out what really happened up here.', speaker: 'meiling'),
];

// ── Chapter 2: The Party ────────────────────────────────────────────────

const List<Line> pfCh2Open = [
  Line('The print isn\'t his. Someone else stood at that rail with him.'),
  Line('Five people had reason to be up here tonight. You sit them down in the living room, one by one.'),
  Line('I\'m his co-founder. I built PayLah\'s whole system. I was in the study on a call when the lights went.', speaker: 'ryan'),
  Line('We broke up in June. I came to give him back his keys. Okay, and to shout at him a little.', speaker: 'sofia'),
  Line('Four million ringgit of my money is gone, Inspector. I came for answers. Now I will never get them.', speaker: 'kamal'),
  Line('I run his diary, his phone, his flat. I was at the bar all night, making sure the ice didn\'t run out.', speaker: 'priya'),
  Line('I\'m on the night desk downstairs. They called me up when it happened. All the cameras were on, ma\'am.', speaker: 'faiz'),
  Line('They all gave you their numbers. Your phone will be busy tonight.'),
];

const List<Line> pfCh2After = [
  Line('Okay. Okay! Someone told me camera 30-C needed "maintenance". I switched it off at 11:45. I didn\'t ask why.', speaker: 'faiz'),
  Line('My phone… I left it on the study charger while I was at the bar. I didn\'t think it mattered.', speaker: 'priya'),
  Line('The study. Where Ryan says he was. The only room with a door onto the balcony.', speaker: 'meiling'),
];

// ── Chapter 3: The Phone ────────────────────────────────────────────────

const List<Line> pfCh3Open = [
  Line('1:50 am. Danial\'s study smells of coffee and printer ink.'),
  Line('Danial\'s phone is in an evidence bag on the desk, and somebody used the shredder tonight.', speaker: 'meiling'),
];

const List<Line> pfCh3After = [
  Line('Someone is wiping Danial\'s cloud backup remotely, right now, from somewhere in this city.'),
  Line('He was going to the police about the money. Somebody made sure he never got there.', speaker: 'meiling'),
  Line('The building\'s security office keeps every log. Time to read them.', speaker: 'meiling'),
];

// ── Chapter 4: The Building ─────────────────────────────────────────────

const List<Line> pfCh4Open = [
  Line('2:40 am. The security office in the basement hums with screens.'),
  Line('Every door, lift and light in this building writes down what it does. Somebody forgot that.', speaker: 'meiling'),
];

const List<Line> pfCh4After = [
  Line('Someone knows exactly how close you are.'),
  Line('The lock and the blackout came from Priya\'s phone, while it sat on a charger in the study. Whoever was in that study used it.', speaker: 'meiling'),
  Line('And someone paid for that camera to go dark.', speaker: 'meiling'),
];

// ── Chapter 5: The Money ────────────────────────────────────────────────

const List<Line> pfCh5Open = [
  Line('3:30 am. The basement car park smells of petrol and rain.'),
  Line('Dr. Wong has her kit open on a patrol car. Kamal hasn\'t left his car. And Faiz\'s locker is right there.', speaker: 'meiling'),
];

const List<Line> pfCh5After = [
  Line('Ryan\'s print on Priya\'s phone. Ryan\'s print on the rail. Ryan\'s admin account on the smart-home.', speaker: 'meiling'),
  Line('But who is Lion Gate? Back to the station.', speaker: 'meiling'),
];

// ── Chapter 6: The Board ────────────────────────────────────────────────

const List<Line> pfCh6Open = [
  Line('4:30 am. The police incident room. Cold coffee, a whiteboard, and a corkboard covered in faces.'),
  Line('Put it all together. Every thread.', speaker: 'meiling'),
];

const List<Line> pfCh6After = [
  Line('Every thread leads to one man, and he\'s on his way to KLIA.'),
  Line('Siren on. We\'re going to the airport.', speaker: 'meiling'),
];

// ── Chapter 7: The Gate ─────────────────────────────────────────────────

const List<Line> pfCh7Gate = [
  Line('5:20 am. KLIA, Gate C17. "Final call for flight MH4 to London."'),
  Line('Ryan Lee is third in the queue, a carry-on bag in one hand, a cufflink missing from his left cuff.'),
  Line('Mr. Lee. You won\'t be making this flight.', speaker: 'meiling'),
  Line('Inspector. I have a meeting in London. Investors. You can\'t just—', speaker: 'ryan'),
  Line('Aisyah, Sofia, Priya, Faiz, Encik Kamal. I asked them all to come. They deserve to hear this.', speaker: 'meiling'),
  Line('Someone on that balcony killed Danial Hakim. And I can prove who.', speaker: 'meiling'),
];

const Map<String, List<Line>> pfCh7Wrong = {
  'sofia': [
    Line('Me? The lift camera has me going down at 11:59, Inspector. I was gone before he hit the ground.', speaker: 'sofia'),
  ],
  'kamal': [
    Line('I was at the bar in front of twenty people. And my money went to PayLah, not to some Lion Gate. You saw the slip.', speaker: 'kamal'),
  ],
  'priya': [
    Line('My phone was on the charger. Someone else used it. You know that. Why are you doing this to me?', speaker: 'priya'),
  ],
  'faiz': [
    Line('I switched off a camera for money. I\'m ashamed of it. But I was downstairs the whole time, on every screen in that office.', speaker: 'faiz'),
  ],
};

const List<Line> pfCh7Weak = [
  Line('That\'s it? That proves nothing, Inspector. And my flight is boarding.', speaker: 'ryan'),
];

const List<Line> pfCh7Confession = [
  Line('Lion Gate Ventures, sole director Ryan Lee. RM 4 million of client money. Danial found out, and he was going to the police in the morning.', speaker: 'meiling'),
  Line('You took Priya\'s phone off the charger. You followed him onto the balcony from the study. At 11:58 you ran "Blackout", and in the dark, you pushed.', speaker: 'meiling'),
  Line('Then you locked the door from the app, so it looked like he was alone out there. You paid Faiz to kill the camera, and you edited the log yourself.', speaker: 'meiling'),
  Line('For a long moment, Ryan says nothing. The boarding gate closes behind him.'),
  Line('I built PayLah. Every line of code. He was the face, I was the engine. And he was going to throw me out and keep it all.', speaker: 'ryan'),
  Line('I only borrowed the money. I was going to put it back. Then he found the invoice, and he wouldn\'t listen. He just wouldn\'t listen.', speaker: 'ryan'),
  Line('He listened to the rail print. And your cufflink. And your admin account. Ryan Lee, you\'re under arrest for the murder of Danial Hakim.', speaker: 'meiling'),
];

const List<Line> pfCh7Epilogue = [
  Line('Three months later.'),
  Line('Lion Gate\'s accounts are frozen, and every ringgit is on its way back to PayLah\'s investors, Encik Kamal\'s included.'),
  Line('Faiz testifies in court. He keeps his job, on the day shift.'),
  Line('At sunrise, Aisyah stands on her brother\'s balcony for the first time. Not near the rail. Never near the rail.'),
  Line('Thank you, Inspector. For not believing them.', speaker: 'aisyah'),
  Line('Below, the city wakes up and starts paying for its morning teh tarik with an app her brother built.'),
];
