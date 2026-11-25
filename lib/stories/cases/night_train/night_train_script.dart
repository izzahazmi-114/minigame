import '../../engine/case_data.dart';

/// The words of The Night Train. Speakers: 'meiling' is you; suspects are
/// roslan, weijie, salmah, victor, nurul; 'wong' and 'conductor' help; null
/// is narration.

// ── Chapter 1: The Chain ────────────────────────────────────────────────

const List<Line> ntCh1Open = [
  Line('The Bintang Timur Express, northbound. KL Sentral to Padang Besar, overnight.'),
  Line('You\'re off duty, Inspector Tan. A few days of rest up north. Cabin 3, Carriage A.'),
  Line('At 11:40 pm, a scream down the corridor. The attendant brought late tea to Cabin 7, and the door wouldn\'t open.'),
  Line('It\'s chained from the inside! Datuk? Datuk Rahim!', speaker: 'nurul'),
  Line('The conductor forces it. The chain hangs from the frame, still whole. Datuk Rahim Othman lies in his bunk. He isn\'t breathing.'),
  Line('The ticket inspector arrives, calm, and quietly steadies Nurul by the arm.'),
  Line('Inspector Tan? I saw your name on the list. I\'m Roslan, the ticket inspector. Whatever you need, I\'ll help.', speaker: 'roslan'),
  Line('The next stop with police is Ipoh, nearly two hours away. Please, Inspector. Whoever did this is still on my train.', speaker: 'conductor'),
  Line('Then nobody gets off until I know who. Let me see that cabin.', speaker: 'meiling'),
];

const List<Line> ntCh1After = [
  Line('The corridor is lit again. At the far end, the door to the vestibule swings slowly on its hinge.'),
  Line('Somebody was standing out here, watching me work.', speaker: 'meiling'),
  Line('"You will answer for Rosli." Three letters. Someone on this line has been threatening him for a long time.', speaker: 'meiling'),
];

// ── Chapter 2: The Passengers ───────────────────────────────────────────

const List<Line> ntCh2Open = [
  Line('12:30 am. The dining car smells of teh tarik and diesel. Everyone who was near Cabin 7 sits at the tables.'),
  Line('The Berkelah Tunnel, 11:15 to 11:21. Six minutes of noise. Where was each of you?', speaker: 'meiling'),
  Line('He was my uncle. I\'m in B09. I was asleep, I swear.', speaker: 'weijie'),
  Line('He sent my son to prison in 2015. I won\'t pretend to cry. I was right here, in the dining car.', speaker: 'salmah'),
  Line('Victor Chan. Cabin 5. I was writing. I didn\'t hear a thing.', speaker: 'victor'),
  Line('I was folding linen, Inspector. In the Carriage A corridor.', speaker: 'nurul'),
  Line('Ticket rounds in Carriage B, the whole time. Here, my log. Times and seats, all of it.', speaker: 'roslan'),
  Line('He lays his ticket punch on the counter beside the log.'),
  Line("My punch stamps the code of the station we're at, so nobody can say they were checked when they weren't.", speaker: 'roslan'),
  Line('You note it down: ticket stamps show the station where the ticket was punched.'),
  Line('They all gave you their numbers. Your phone will be busy tonight.'),
];

const List<Line> ntCh2After = [
  Line('Okay. I went to his cabin at 10:50. I owe money, a lot of it. He said no. I left by eleven. He was alive.', speaker: 'weijie'),
  Line('Fine. I know who he was. I\'m writing about his old cases. One of them most of all.', speaker: 'victor'),
  Line('Rosli Hassan. Jailed by Rahim in 2009 for armed robbery. He swore he was innocent. He died inside in 2012.', speaker: 'victor'),
  Line('Rosli. The name on the letters, and on the clipping in his wallet.', speaker: 'meiling'),
];

// ── Chapter 3: The Empty Cabin ──────────────────────────────────────────

const List<Line> ntCh3Open = [
  Line('1:10 am. Ipoh in twenty minutes.'),
  Line('Cabin 6 is next door to the judge, and it shares a connecting door with him. Who\'s in it?', speaker: 'meiling'),
  Line('Nobody, Inspector. A "Mr R. Hassan" booked it. He never boarded.', speaker: 'roslan'),
  Line('Nurul unlocks it with her master key and steps back. Her hands are shaking.'),
];

const List<Line> ntCh3Prints = [
  Line('Someone went from this cabin into Cabin 7, through that door.', speaker: 'meiling'),
  Line('I\'ll need everyone\'s prints. To rule people out.', speaker: 'meiling'),
  Line('Of course. Me first.', speaker: 'roslan'),
  Line('One by one they press their fingers to your ink pad. Nobody refuses.'),
  Line('The conductor hurries up the corridor with a printout. The keycard log for every door in Carriage A.'),
];

const List<Line> ntCh3Card = [
  Line('STAFF-02 opened the empty cabin twice, in the tunnel. Whose card is it?', speaker: 'meiling'),
  Line('STAFF-02 is my card. It went missing tonight. I thought Nurul borrowed it.', speaker: 'roslan'),
  Line('Down the corridor, Nurul stops folding. She looks at Roslan, then at the floor.'),
  Line('You go back to Cabin 3 to write it all down.'),
];

const List<Line> ntCh3After = [
  Line('A folded note on the floor of your cabin. The corridor outside is empty.'),
  Line('"Get off at Ipoh, Inspector. Before it\'s you."'),
  Line('So they know I\'m close. Good.', speaker: 'meiling'),
];

// ── Chapter 4: Ipoh ─────────────────────────────────────────────────────

const List<Line> ntCh4Open = [
  Line('1:35 am. The Bintang Timur stands at Ipoh. Rain on the platform roof, a tea stall pulling down its shutter.'),
  Line('Ipoh police can\'t come out. A crash on the highway, every car is there. They\'ll meet us at Padang Besar.', speaker: 'conductor'),
  Line('We leave at 1:40, Inspector. I can\'t hold the train.', speaker: 'conductor'),
  Line('Then I stay on board.', speaker: 'meiling'),
  Line('Your phone buzzes. A message from Nurul.'),
  Line('"Not a passenger." Then who?', speaker: 'meiling'),
  Line('You walk up the train to the pantry.'),
];

const List<Line> ntCh4Walk = [
  Line('The van. That\'s the very back of the train.', speaker: 'meiling'),
  Line('You walk the whole train back: the dining car, Carriage A, the sleeping berths of B, the empty staff compartment.'),
  Line('The luggage van is dark and cold. You ring Nurul\'s number.'),
  Line('Somewhere among the parcels, a phone starts to buzz.'),
];

const List<Line> ntCh4Found = [
  Line('Behind the last cage, beside her phone, you find Nurul.'),
  Line('She is dead. There is nothing you can do for her.'),
  Line('Footsteps behind you. Victor Chan, out of breath, in the doorway.'),
  Line('I heard you go past. Is that… oh, God.', speaker: 'victor'),
  Line('Wei Jie. I saw him heading back this way at Ipoh. Ten minutes ago, maybe less.', speaker: 'victor'),
  Line('Encik Roslan comes in behind him, cap in his hands.'),
  Line('Inspector. I\'ll keep everyone in their cabins. Keep my radio on channel 2. Whatever you need.', speaker: 'roslan'),
  Line('Nobody touches anything. I need to see her phone.', speaker: 'meiling'),
];

const List<Line> ntCh4Back = [
  Line('"It was the…" The what, Nurul?', speaker: 'meiling'),
  Line('A navy sleeve with a torn cuff. Every member of staff on this train wears navy.', speaker: 'meiling'),
  Line('Back in Cabin 3, you lock the door. The train pulls out of Ipoh and into a tunnel.'),
];

const List<Line> ntCh4After = [
  Line('Silence. Then only the rails again.'),
  Line('Whoever that was knows I have her phone.', speaker: 'meiling'),
  Line('I\'m not getting off this train.', speaker: 'meiling'),
];

// ── Chapter 5: The Torn Notebook ────────────────────────────────────────

const List<Line> ntCh5Open = [
  Line('2:55 am. Taiping slides away behind you. You were gone ten minutes.'),
  Line('Your cabin has been searched. Your bag is tipped out, and the pages of your notebook are torn out and gone.'),
  Line('Whoever did this thinks I\'ve written down something that scares them.', speaker: 'meiling'),
  Line('Encik Roslan stops at the open door.'),
  Line('Inspector? I saw your door. Is anything missing? I\'ll write a report.', speaker: 'roslan'),
  Line('Nothing I can\'t replace. Thank you, Encik Roslan.', speaker: 'meiling'),
  Line('I\'ll be on my rounds at the back. Call me on the radio, any time.', speaker: 'roslan'),
  Line('Puan Salmah, in her shawl, is waiting further down the corridor.'),
  Line('I couldn\'t sleep, so I sat in the dining car. Someone was in the pantry before Taiping, tearing paper. I didn\'t see who.', speaker: 'salmah'),
];

const List<Line> ntCh5Diary = [
  Line('"This year, the inspector. I know that face. Rosli\'s eyes."', speaker: 'meiling'),
  Line('He knew someone on this train. Someone in uniform.', speaker: 'meiling'),
  Line('Roslan is on his rounds. His compartment is empty.', speaker: 'meiling'),
  Line('You walk back through the sleeping train to the staff compartment.'),
];

const List<Line> ntCh5After = [
  Line('Roslan bin Hassan. Rosli Hassan. Family.', speaker: 'meiling'),
  Line('His print on a door he never touched. His cuff on the latch. A log full of tickets he never punched.', speaker: 'meiling'),
  Line('You key the staff radio. "Guard, this is Inspector Tan. Stop the train. Nobody gets off."'),
  Line('Static. No answer.'),
  Line('Then the brakes bite, hard, and the train jerks to a halt in the dark.'),
];

// ── Chapter 6: Lights Out ───────────────────────────────────────────────

const List<Line> ntCh6Open = [
  Line('3:20 am. A signal stop near Gunung Semanggol. Paddy fields, no station, no lights.'),
  Line('You reach Carriage B. The guard\'s radio is in the van, through the door at the far end.'),
  Line('Then every light on the train dies at once. The air-con stops. Somebody in a berth murmurs and turns over.'),
  Line('Your radio clicks.'),
  Line('You should have got off at Ipoh, Inspector.', speaker: 'roslan'),
  Line('Behind you, at the A end of the carriage, a torch comes on.'),
];

const List<Line> ntCh6After = [
  Line('The lights flicker and come back. The engine hums. The train moves on.'),
  Line('In Carriage B, Roslan is at his post, punching a ticket for a sleepy passenger as if nothing happened.'),
  Line('He doesn\'t look up. He doesn\'t know whether you got through.'),
  Line('Padang Besar at six. Just keep him on this train.', speaker: 'meiling'),
];

// ── Chapter 7: The Border ───────────────────────────────────────────────

const List<Line> ntCh7Platform = [
  Line('6:00 am. Padang Besar, the border. Dawn, and police waiting on the platform.'),
  Line('Everyone is brought out onto the platform: Wei Jie, Puan Salmah, Victor Chan. And Encik Roslan, cap straight, in a fresh jacket.'),
  Line('A long night, Inspector. I\'m glad you\'re safe.', speaker: 'roslan'),
  Line('Someone on this train killed Datuk Rahim Othman. And I can prove who.', speaker: 'meiling'),
];

const Line _whistle = Line('Down the platform, the departure whistle blows. Think again.');

const Map<String, List<Line>> ntCh7Wrong = {
  'weijie': [
    Line('I begged him for money, and I\'m ashamed of it. But I was asleep in B09. Ask the uncle in B10.', speaker: 'weijie'),
    Line('And at Ipoh I was on the platform having a smoke. I never went in that van.', speaker: 'weijie'),
    _whistle,
  ],
  'salmah': [Line('I hated him for years, Inspector. Hating is not killing. I sat in the dining car all through that tunnel.', speaker: 'salmah'), _whistle],
  'victor': [Line('I wanted his story, not his life. I was in Cabin 5 with my headphones on.', speaker: 'victor'), _whistle],
  'nurul': [Line('She can\'t answer you, Inspector. Not any more.'), _whistle],
};

const List<Line> ntCh7Weak = [
  Line('That\'s all, Inspector? That proves nothing.', speaker: 'roslan'),
  Line('He straightens his cap and waits for you to get it wrong.'),
];

const List<Line> ntCh7Confession = [
  Line('Roslan looks at the platform for a long time. Then he takes off his cap.'),
  Line('Rosli was my little brother. On the night of that robbery, he was at home with our mother.', speaker: 'roslan'),
  Line('One witness. Rahim wouldn\'t let the lawyer ask him a single question. He died in prison three years later.', speaker: 'roslan'),
  Line('Rahim rode this train every year, the same night, to his wife\'s grave. So I took this job, and I waited.', speaker: 'roslan'),
  Line('Cabin 6 was mine. "R. Hassan." I changed his tea at 10:50. In the tunnel, nobody hears anything.', speaker: 'roslan'),
  Line('My card for the cabin, my key for the connecting door. The chain, I never touched.', speaker: 'roslan'),
  Line('Nurul saw my sleeve. She sent you a message, and I read it over her shoulder.', speaker: 'roslan'),
  Line('I won\'t tell you I\'m sorry about him. About her, I am. Every minute.', speaker: 'roslan'),
  Line('Roslan bin Hassan, I\'m arresting you for the murders of Datuk Rahim Othman and Nurul Izzati.', speaker: 'meiling'),
  Line('He holds out his wrists, as calm as he was all night.'),
];

const List<Line> ntCh7Epilogue = [
  Line('The Bintang Timur stands empty at the border, its engine ticking as it cools.'),
  Line('A week later Victor Chan\'s story runs: "The Rosli Hassan Case: The Questions Nobody Asked." The case is reopened.'),
  Line('Whether Rosli was innocent, nobody can say yet. Maybe nobody ever will.'),
  Line('Puan Salmah sits with you on a bench at the end of the platform. She buys two teh tarik and says nothing for a long time.'),
  Line('You did right by that girl, Inspector.', speaker: 'salmah'),
  Line('Nurul Izzati was twenty-four. Her new uniform still had the creases in it.'),
];
