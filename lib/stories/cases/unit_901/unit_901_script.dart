import '../../engine/case_data.dart';

/// The words of Unit 9-01. Speakers: 'anis' is you; suspects are zafran,
/// mira, danish and teoh; 'tan', 'mum' and 'rajan' are others; null is
/// narration. Hairul and Aleya speak inside narration.

// ── Chapter 1: A Life of My Own ─────────────────────────────────────────

const List<Line> u9Ch1Open = [
  Line('Meranti & Co., Bangsar South. Friday evening. Four months into your first real job.'),
  Line('The client from Seri Damai Homes is on the big screen, waiting. Your taglines are on the board.'),
  Line('Nervous? Don\'t be. You wrote these. You know them better than anyone.', speaker: 'zafran'),
  Line('Zafran Idris, your team head. He hired you straight out of university. He sets a kopi on your desk and winks.'),
  Line('For luck. Go on, show them.', speaker: 'zafran'),
];

const List<Line> u9Ch1Won = [
  Line('The client signs off with a thumbs-up. The whole floor cheers. Somebody pops a party popper over Farah\'s head.'),
  Line('Everyone? Those were Anis\'s taglines. Four months in. Remember the name.', speaker: 'zafran'),
  Line('Zafran, please. Everyone\'s looking.', speaker: 'anis'),
  Line('Let them look. Now go home and eat something. That\'s an order from your boss and your neighbour.', speaker: 'zafran'),
  Line('You drive home in your old white Myvi, singing along to the radio.'),
];

const List<Line> u9Ch1Home = [
  Line('Residensi Kenanga, Cheras. Floor 9. Your floor.'),
  Line('The corridor smells of somebody\'s sambal. Behind one door, the football is on. Behind another, a child is practising the recorder, badly.'),
  Line('Unit 9-01. My flat. I still can\'t believe it.', speaker: 'anis'),
];

const List<Line> u9Ch1Mum = [
  Line('Your phone rings. Mum, on video from Kuala Kangsar, the kitchen steaming behind her.'),
  Line('Adik! Dah makan? Your face looks thin. Are you eating? Are you sleeping? Tell me the truth.', speaker: 'mum'),
];

const List<Line> u9Ch1Laundry = [
  Line('Mum hangs up. Somewhere down the corridor, a door bangs.'),
  Line('Laundry. Then bed. Then a whole weekend of nothing at all.', speaker: 'anis'),
];

const List<Line> u9Ch1Morning = [
  Line('You fall asleep on the sofa with the TV on, happy.'),
  Line('Saturday, 7:10 am.'),
  Line('A scream in the corridor. A child\'s scream, on and on.'),
  Line('You run out barefoot. Aleya from 9-05 stands at the door of 9-02, a bag of roti canai at her feet. The door is open.'),
  Line('Hairul Nizam is lying on his floor. He isn\'t moving. He isn\'t going to.'),
  Line('You pull Aleya away and hold her, and you don\'t let her look back.'),
  Line('Someone call the guard. Someone call the police. Please.', speaker: 'anis'),
];

// ── Chapter 2: Suspect ──────────────────────────────────────────────────

const List<Line> u9Ch2Open = [
  Line('Saturday, mid-morning. Police tape across 9-02. Officers in the corridor, and the lift held on Floor 9.'),
  Line('A tired-looking man in a batik shirt finds you outside your door.'),
  Line('Cik Anis Raihana? Inspector Tan, Cheras district. You live next door to Encik Hairul.', speaker: 'tan'),
  Line('What happened to him?', speaker: 'anis'),
  Line('He was struck. Hard.', speaker: 'tan'),
  Line('Something heavy. We haven\'t released what.', speaker: 'tan'),
];

const List<Line> u9Ch2Tan = [
  Line('Two officers carry a bag out of the laundry room. Something white inside it.'),
  Line('Before we go any further, Cik Anis. Is there anything you want to say to me?', speaker: 'tan'),
];

const List<Line> u9Ch2Station = [
  Line('Cheras police station. A small grey room, and a cup of Milo nobody drinks.'),
  Line('Five things, Cik Anis. Tell me which one is wrong.', speaker: 'tan'),
];

const List<Line> u9Ch2OneDown = [
  Line('A parcel for him, left at your door by mistake at 7:15. So you knocked to give it back.', speaker: 'tan'),
  Line('Fine. That explains your prints. One down. Four to go.', speaker: 'tan'),
  Line('They keep you overnight. You don\'t sleep.'),
  Line('On Sunday night you are released on police bail. A week from Monday, the prosecutor decides whether to charge you with murder.'),
  Line('If they charge you, it\'s Section 302. You understand what that means.', speaker: 'tan'),
  Line('You do. The death penalty.'),
];

const List<Line> u9Ch2Home = [
  Line('Home. There is grey fingerprint powder on your door. The flat feels like somebody else\'s.'),
  Line('Your phone won\'t stop buzzing. The residents\' group.'),
  Line('Okay. Think. Somebody put me in that flat. So what did I miss?', speaker: 'anis'),
];

const List<Line> u9Ch2After = [
  Line('Everyone was somewhere. Everyone has a story. And I\'m the only one anybody saw.', speaker: 'anis'),
  Line('Through the wall, from the empty flat next door, nothing at all.'),
];

// ── Chapter 3: The Man Next Door ────────────────────────────────────────

const List<Line> u9Ch3Open = [
  Line('Monday. You can\'t face the drive, so you take the train to the office. You don\'t know what else to do. Nobody quite meets your eye.'),
  Line('Except Zafran. He comes straight over and pulls a chair up to your desk.'),
  Line('Anis. Whatever you need. A lawyer, a lift, a meal. I mean it.', speaker: 'zafran'),
  Line('And take the week off. Fully paid. Don\'t argue, I\'ve already told HR.', speaker: 'zafran'),
];

const List<Line> u9Ch3Thanks = [
  Line('Thank you. For all of it.', speaker: 'anis'),
  Line('You\'d do the same for me. Go home. Rest. Call me if anyone gives you trouble.', speaker: 'zafran'),
];

const List<Line> u9Ch3Teoh = [
  Line('Back at Kenanga, the tape is gone from 9-02. The police have released the flat.'),
  Line('Uncle Teoh is waiting by the door with the committee key. He won\'t look at you.'),
  Line('I only wrote what I saw. You understand? I only wrote what I saw.', speaker: 'teoh'),
  Line('Then let me see what you didn\'t, Uncle.', speaker: 'anis'),
  Line('He unlocks 9-02 and steps back. The power is off. You switch on your phone torch.'),
];

const List<Line> u9Ch3Text = [
  Line('The text sits on your screen. "You know what you did."'),
  Line('Then you see his laptop. A message queued for this morning, 10:00 am. Sent.'),
  Line('He scheduled them. Dozens of them. To me. What did he think I did?', speaker: 'anis'),
  Line('And a brake-bleed kit, last Thursday. The only thing of mine he ever asked about was my car.', speaker: 'anis'),
  Line('You take the stairs down to B2.'),
];

const List<Line> u9Ch3Reveal = [
  Line('My brake line. He cut my brake line.', speaker: 'anis'),
  Line('Today. If I\'d driven to work this morning, on the highway, at speed…', speaker: 'anis'),
  Line('He was going to kill me.', speaker: 'anis'),
  Line('Across the car park, the little red light in the car opposite blinks on, and off, and on.'),
];

const List<Line> u9Ch3Danish = [
  Line('Back on Floor 9, the door of 9-03 opens a crack. Danish Iskandar, headset round his neck, hood up, not quite looking at you.'),
  Line('Kak Anis? Everyone in the group is saying stuff. I don\'t think you did it. If you need help with computer stuff, or whatever. I\'m good at computer stuff.', speaker: 'danish'),
];

const List<Line> u9Ch3After = [
  Line('That night you lock the door twice and sleep with the lights on.'),
  Line('Someone wanted me dead. Someone else wanted me blamed. Maybe they\'re the same person. Maybe they\'re not.', speaker: 'anis'),
];

// ── Chapter 4: Dinner ───────────────────────────────────────────────────

const List<Line> u9Ch4Open = [
  Line('Tuesday. Six days to the charge.'),
  Line('They\'ve all said where they were. Time to see who was telling the truth.', speaker: 'anis'),
  Line('Kak Mira catches you at the lift with a plate of kuih wrapped in foil.'),
  Line('Anis, sayang, come in for tea later. Aleya misses you. And you must eat.', speaker: 'mira'),
];

const List<Line> u9Ch4Book = [
  Line('Uncle Teoh. Your glasses. Your letter from the eye clinic. Did you really see my face?', speaker: 'anis'),
  Line('Of course I saw. White cardigan. Long hair. Who else?', speaker: 'teoh'),
  Line('Then read me your book, Uncle. Next to the camera printout.', speaker: 'anis'),
];

const List<Line> u9Ch4Teoh = [
  Line('Uncle Teoh takes off his glasses and rubs his eyes for a long time.'),
  Line('Cataracts. Both eyes. If my son finds out, he puts me in a home in Ipoh. So I tell nobody.', speaker: 'teoh'),
  Line('I saw a white cardigan and long hair. I wrote "girl from 9-01" because who else wears it? I am sorry, Anis. I am so sorry.', speaker: 'teoh'),
  Line('From now on, whatever you need. The committee keys, the guardhouse. Anything.', speaker: 'teoh'),
];

const List<Line> u9Ch4Danish = [
  Line('Danish is waiting outside 9-03, chewing his sleeve.'),
  Line('Okay. I lied. I wasn\'t asleep. I streamed, like every Friday. Then I deleted it.', speaker: 'danish'),
  Line('Why?', speaker: 'anis'),
  Line('Because I cried on it. Live. About failing my second year. My parents think I\'m top of the class.', speaker: 'danish'),
  Line('The platform keeps deleted videos for fourteen days. I can get it back. Give me a day.', speaker: 'danish'),
  Line('Danish. Thank you.', speaker: 'anis'),
];

const List<Line> u9Ch4Dinner = [
  Line('That evening, Zafran takes you to a quiet place in Bangsar. Candles, a long menu, a waiter who knows his name.'),
  Line('You haven\'t eaten properly since Friday. Don\'t lie. I can tell.', speaker: 'zafran'),
  Line('He makes you laugh, twice, about the client. For a whole hour, you almost forget.'),
  Line('I believe you, Anis. I need you to know that. Whatever happens, I\'m on your side.', speaker: 'zafran'),
];

const List<Line> u9Ch4Question = [
  Line('He puts down his fork.'),
  Line('Who do you think did it? Honestly.', speaker: 'zafran'),
];

// ── Chapter 6: The Night of the Murder ──────────────────────────────────

const List<Line> u9Ch6Open = [
  Line('Saturday. Two days to the charge.'),
  Line('Kak Mira catches you in the corridor and won\'t take no. Tea, kuih, and the fan on full.'),
  Line('You look so tired, sayang. Sit. Eat. Aleya, say hello to Kak Anis.', speaker: 'mira'),
  Line('Aleya doesn\'t look up from her drawing. When her mother goes to the kitchen, she pushes a torn-up page across the table, and puts a finger to her lips.'),
];

const List<Line> u9Ch6Drawing = [
  Line('A woman in a long white jacket, walking down a dark corridor. Then the same woman on a balcony, with fire in a tin.'),
  Line('Aleya points at the woman\'s face, then at the kitchen door.'),
  Line('Along the bottom, in pencil: "MAMA SAID NEVER TELL. MAMA SAID IT WAS A DREAM."'),
  Line('Kak Mira\'s phone rings. "Hospital," she says, and takes it into the bedroom.'),
];

const List<Line> u9Ch6Balcony = [
  Line('She was home. She wore my cardigan. She burned something.', speaker: 'anis'),
  Line('You thank Kak Mira for the tea, and you go home and shut the door, and you sit on the floor with your back to it.'),
];

const List<Line> u9Ch6Cars = [
  Line('Hairul had three cars on his list. Page 1 was mine. Page 3 was a man who was abroad. Page 2 is ash on Kak Mira\'s balcony.', speaker: 'anis'),
];

const List<Line> u9Ch6CarsDone = [
  Line('Kak Mira had a white Myvi in 2023. She changed the bumper two weeks after the hit-and-run, and sold the car a month later.'),
  Line('He asked her about her car, and she pointed him at mine.', speaker: 'anis'),
  Line('Your phone buzzes. Mum.'),
];

const List<Line> u9Ch6Guard = [
  Line('Uncle Teoh meets you at the guardhouse with the committee password written on his hand.'),
  Line('Nobody asked me for the stairwell cards. Nobody asked. So I never said. I am asking you to forgive an old man twice.', speaker: 'teoh'),
  Line('He types it in with one finger. The old beige PC wheezes, and the stairwell log for Friday night fills the screen.'),
];

const List<Line> u9Ch6Stairs = [
  Line('Card 9-07. Zafran\'s card. Up from B2 at 11:31, onto Floor 9 at 11:33. Back down at 11:52.', speaker: 'anis'),
  Line('He told the police he was at the gym till 12:15.', speaker: 'anis'),
  Line('Uncle Teoh prints the page and the B2 gate log, and folds them into your hand without a word.'),
];

const List<Line> u9Ch6Night = [
  Line('That night you sit at the table and lay it all out. His story, line by line, against everything you have.'),
];

const List<Line> u9Ch6Close = [
  Line('Two days. One meeting with the prosecutor. Everything you have fits on one table.'),
  Line('Zafran killed Hairul. Kak Mira put me in his flat. And neither of them knows about the other.', speaker: 'anis'),
];

// ── Chapter 7: The Charge ───────────────────────────────────────────────

const List<Line> u9Ch7Open = [
  Line('Monday, 9:00 am. A meeting room at Cheras police station. Inspector Tan, and a deputy public prosecutor with a thick file and no patience.'),
  Line('The prosecutor taps her watch.'),
  Line('You have this meeting, Cik Anis. Then I decide. Make it count.', speaker: 'tan'),
  Line('You open your notebook. Zafran is outside in the corridor, waiting for you, the way he always does. Kak Mira is at home with Aleya.'),
];

// ── The accusation ──────────────────────────────────────────────────────

const Map<String, List<Line>> u9Wrong = {
  'mira': [Line('Me? Sayang, I have a daughter to raise. I was at work.', speaker: 'mira')],
  'danish': [Line('I was streaming! It\'s all on the video!', speaker: 'danish')],
  'teoh': [Line('I am an old man with bad eyes, Anis. That is all I am.', speaker: 'teoh')],
};

const List<Line> u9Weak = [Line('That won\'t hold, Anis.', speaker: 'tan')];

/// Kak Mira's half of every confession: she framed you, and never knew who
/// the killer was.
const List<Line> u9MiraConfesses = [
  Line('Kak Mira breaks before anyone asks her a second question.'),
  Line('The car. It was me, in 2023. I was so tired, I didn\'t even see them. And then he moved in, and asked about the car, and I gave him yours.', speaker: 'mira'),
  Line('I put on your cardigan. I dropped your clip. I tore out the page. I never knew who killed him. I swear on Aleya, I never knew.', speaker: 'mira'),
];

const List<Line> u9Confession = [
  Line('Zafran looks at you across the table for a long time.'),
  Line('He was going to kill you. I wasn\'t going to let him.', speaker: 'zafran'),
  ...u9MiraConfesses,
];

const List<Line> u9Epilogue = [
  Line('The charge against you is dropped that afternoon.'),
  Line('Aleya goes to her grandmother in Kuantan. On her last day, she gives you a new drawing: you, smiling, at the door of 9-01.'),
  Line('You leave flowers on a grave in Cheras. Suraya, and Iman, aged seven.'),
  Line('He was wrong about me. He wasn\'t wrong that someone did it.', speaker: 'anis'),
  Line('Unit 9-01 is yours again. It takes a long time to feel like it.'),
];

const List<Line> u9BadEnding = [
  Line('The prosecutor closes the file. Section 302.'),
  Line('Months later, the verdict. Guilty.'),
  Line('The judge reads the sentence, and after the first word you stop hearing anything at all.'),
  Line('In an empty flat on Floor 9, Aleya\'s drawing is still pinned to the fridge.'),
];
