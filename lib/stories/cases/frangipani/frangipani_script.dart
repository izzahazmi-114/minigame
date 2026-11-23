import '../../engine/case_data.dart';

/// The words of The Frangipani House. Speakers: 'aziz' is you; suspect
/// ids are rohana, adam, som, lim, farid; null is narration.

// ── Chapter 1: The Storm ────────────────────────────────────────────────

const List<Line> ch1Arrival = [
  Line('Bukit Damar, 1987. The road up the hill is a river of red mud, and the rain will not stop.'),
  Line('You are Inspector Aziz Rahman. Tan Sri Harun Malik invited you to dinner at Villa Kemboja: "a private matter," his letter said.'),
  Line('The others are already at the table.'),
  Line('Aziz! You came. Sit, sit. The rendang is getting cold.', speaker: 'harun'),
  Line('My wife, Rohana. My son, Adam. Dr. Lim, my oldest friend. Farid, who runs the estate better than I ever did.', speaker: 'harun'),
  Line('He talks about you all the time, Inspector. I thought you would be taller.', speaker: 'rohana'),
  Line('Ayah, are you going to tell us what this is about, or do we keep guessing?', speaker: 'adam'),
  Line('At breakfast, Adam. I have an important announcement. Everyone will know at breakfast.', speaker: 'harun'),
  Line('Adam pushes his chair back so hard it scrapes the floor, and storms out.'),
  Line('Mak Som brings Tan Sri his herbal drink, as she does every night at ten.'),
  Line('Drink it warm, Tan Sri. And close your window tonight. The kemboja is flowering. She always comes when it flowers.', speaker: 'som'),
  Line('Superstition, Mak Som. Goodnight.', speaker: 'lim'),
  Line('At 11:40, every light in the house goes out.'),
  Line('Torches! Mak Som, where are the torches?', speaker: 'farid'),
  Line('Someone has to get the power back. The fuse cupboard is off the kitchen.', speaker: 'aziz'),
];

const List<Line> ch1Laugh = [
  Line('The lights stutter back on. Everyone is in the hall, pale and quiet.'),
  Line("Then, from the garden, a woman's laugh. High and slow. It goes on too long."),
  Line('Pontianak…', speaker: 'som'),
  Line("It's the wind in the banyan, Mak Som. Everyone, go to bed. Lock your doors.", speaker: 'lim'),
  Line('You lie awake listening to the rain. At some point, you sleep.'),
];

// ── Chapter 2: The Body ─────────────────────────────────────────────────

const List<Line> ch2Morning = [
  Line('A scream tears through the house at dawn.'),
  Line("Mak Som is in the doorway of Tan Sri's room, her hands over her mouth."),
  Line('Tan Sri Harun is dead.'),
  Line("I'm sorry. His heart. He was sixty-eight, and he didn't take care of it. It was quick, I think.", speaker: 'lim'),
  Line('The window is open. The flowers… she came in through the window. She came for him.', speaker: 'som'),
  Line('Nobody touches anything. The road is flooded and the phone line is down. Until it clears, I am the police here.', speaker: 'aziz'),
];

const List<Line> ch2After = [
  Line('Someone wanted this to look like a ghost. And someone put something in his drink.', speaker: 'aziz'),
  Line('A sedative? Impossible. Who would even…', speaker: 'lim'),
  Line('Dr. Lim looks at the cup for a long moment, then away.'),
  Line('Tan Sri kept his important papers in the study. If he had a secret, it will be there.', speaker: 'farid'),
];

// ── Chapter 3: The Study ────────────────────────────────────────────────

const List<Line> ch3Enter = [
  Line("Harun's study smells of old paper and pipe smoke. The rain has eased to a whisper."),
  Line('Whatever he meant to say at breakfast, he wrote it down. He always did.', speaker: 'aziz'),
];

const List<Line> ch3After = [
  Line('You read the decoded lines twice. "Someone I trust is selling my land behind my back."'),
  Line('Not a ghost. Not a stranger. Someone he trusted.', speaker: 'aziz'),
  Line('Downstairs, the household is gathering in the drawing room. Time to ask some questions.'),
];

// ── Chapter 4: The Questions ────────────────────────────────────────────

const List<Line> ch4Questions = [
  Line('The drawing room. Five faces in the firelight. One of them is lying.'),
  Line('Where were you all at a quarter to midnight?', speaker: 'aziz'),
  Line('In my room. I rang for tea, and Mak Som brought it up. Ask her.', speaker: 'rohana'),
  Line('In my kitchen, where I always am. I do not walk this house at night. Not while she walks.', speaker: 'som'),
  Line("Fine. I was outside, at the gate. Paying back a man I owe money to. Happy? It's not a crime.", speaker: 'adam'),
  Line('In the estate office, doing the accounts. I work late. Tan Sri liked the books tidy.', speaker: 'farid'),
  Line('Asleep, I am afraid. I took something for my back and slept through the whole thing.', speaker: 'lim'),
];

const List<Line> ch4After = [
  Line('All right. Yes. Dr. Lim asked me to open the title office for him, twice. He said Tan Sri wanted some papers copied. I… did not ask why.', speaker: 'farid'),
  Line('And the tray… I left it on the hall table at five past ten, when Puan Sri rang. Only for a minute. Ya Allah, only a minute.', speaker: 'som'),
  Line('A minute is enough.', speaker: 'aziz'),
  Line("Outside, the rain has stopped. And from the banyan, the laugh begins again.", speaker: null),
];

// ── Chapter 5: The Banyan Tree ──────────────────────────────────────────

const List<Line> ch5Night = [
  Line('You step out into the garden. The air is thick with the sweet smell of frangipani.'),
  Line('The mud remembers everyone who walked here last night.', speaker: 'aziz'),
];

const List<Line> ch5Reveal = [
  Line('Your heart is still hammering. You make yourself look again.'),
  Line('It sways on a string: a white dress and a long black wig. A puppet. A cord runs from the pulley back towards the house.'),
  Line('The ghost has a string… and somebody pulled it.', speaker: 'aziz'),
];

// ── Chapter 6: The Ashes ────────────────────────────────────────────────

const List<Line> ch6Ashes = [
  Line('Back in the house, the drawing-room fire has finally cooled.'),
  Line('Whoever did this burned something last night. And whoever did this sleeps in the guest wing.', speaker: 'aziz'),
];

const List<Line> ch6After = [
  Line('The lamp flares. Mak Som is standing in the doorway, shaking.'),
  Line('I heard you call out, Inspector. In the dark, I thought… I thought she had come for you too.', speaker: 'som'),
  Line('No ghosts, Mak Som. Only a man with a tape recorder, a sedative and a very good reason to keep Tan Sri quiet.', speaker: 'aziz'),
  Line('Gather everyone in the drawing room.', speaker: 'aziz'),
];

// ── Chapter 7: The Accusation ───────────────────────────────────────────

const List<Line> ch7Gather = [
  Line('Everyone is in the drawing room. The fire has burned down to embers. Outside, a car engine: the road has opened at last.'),
  Line('Last night someone in this room killed Tan Sri Harun, and dressed it up as a ghost story.', speaker: 'aziz'),
  Line('A pontianak, you said, Mak Som. The petals, the hair, the claw marks, the laugh in the tree. It was all made for you to believe.', speaker: 'aziz'),
  Line('Then who?', speaker: 'rohana'),
  Line('That is what I am about to tell you. And I can prove it.', speaker: 'aziz'),
];

const Map<String, List<Line>> ch7Wrong = {
  'rohana': [
    Line('Me? I was in my room. Mak Som saw me there with my tea.', speaker: 'rohana'),
    Line('It is true, Inspector. I took the tea up myself at a quarter to twelve.', speaker: 'som'),
  ],
  'adam': [
    Line('I was at the gate paying off a debt. Look at my boots, Inspector: they never went near that window.', speaker: 'adam'),
  ],
  'som': [
    Line('Forty years I have served this family. Forty years! I loved him like my own brother.', speaker: 'som'),
    Line('Her flat slippers only went to the herb bed. She never left the kitchen side of the house.', speaker: 'aziz'),
  ],
  'farid': [
    Line('I opened a door for the wrong man, and I will regret it all my life. But I was in the office all night. The night watchman saw my lamp.', speaker: 'farid'),
  ],
};

const List<Line> ch7Weak = [
  Line('That is a story, Inspector, not proof. A court would laugh you out of the room.', speaker: 'lim'),
];

const List<Line> ch7Confession = [
  Line('Dr. Lim Wei Ming. You forged Harun\'s signature and sold his land. When he found out, you killed him.', speaker: 'aziz'),
  Line('For a long time, Dr. Lim says nothing. Then he takes off his glasses, and suddenly looks very old.'),
  Line('Do you know what a doctor earns in a town like this? I gave Harun forty years. He gave me his old cars.', speaker: 'lim'),
  Line('A few parcels of land he never even walked on. He would never have noticed… but he did. "At breakfast," he said. "Everyone will know."', speaker: 'lim'),
  Line('The sleeping draught was easy. The fuse was easy. Mak Som had told the pontianak story so many times, I only had to give it a voice.', speaker: 'lim'),
  Line('A tape of my niece laughing, slowed down. A dress on a pulley. I thought, who looks for a murderer when there is a ghost?', speaker: 'lim'),
  Line('I do.', speaker: 'aziz'),
];

const List<Line> ch7Epilogue = [
  Line('The police take Dr. Lim down the hill in the grey morning light.'),
  Line('A week later, they bury Tan Sri Harun under the rain trees on the estate.'),
  Line('When the mourners have gone, you stay a while by the grave.'),
  Line('There are fresh frangipani petals on the earth. Nobody saw anyone leave them.'),
  Line('And somewhere in the trees, very softly, someone laughs.'),
];
