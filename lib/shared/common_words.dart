/// Everyday English words that kids know, by first letter. Typing games pick
/// their targets from here, Word Guess picks its answers (the 5-letter ones)
/// and the Word Chain computer plays from it.
const Map<String, String> _byLetter = {
  'a': 'able above acid act actor add adult afraid after again agent air alarm album alive allow alone always amazing angel angry animal ankle answer ant apple april area argue arm army arrow art artist ask asleep aunt autumn award awful',
  'b': 'baby back bacon bad bag bake ball balloon banana band bank barn basket bat bath beach bean bear beard beat bed bee begin bell belt bench berry bike bird birthday black blanket blue boat body bone book boot bottle box boy brain bread brick bridge bright brother brown brush bubble bucket bug build bus butter button',
  'c': 'cab cake camel camera camp candle candy cap car card care carpet carrot carry castle cat catch cave chair chalk cheese cherry chess chicken child chin circle city clap class clean climb clock cloud clown coat coffee coin cold color comb cook cookie corn couch cow crab crayon cream crown cry cup curtain',
  'd': 'dad dance danger dark date day deer desk diamond dice dig dinner dinosaur dirt dish doctor dog doll dolphin donkey door dot dragon draw dream dress drink drive drop drum dry duck dust',
  'e': 'eagle ear early earth east easy eat echo edge egg eight elbow elephant eleven empty end enemy energy engine enjoy enter envelope equal eraser escape evening event every exit expert explore extra eye',
  'f': 'face fact fair fairy fall family fan farm fast father feather feed feet fence field fight film find finger fire fish five flag flame flat floor flower fly fog food foot forest fork fox friend frog fruit fun funny',
  'g': 'game garden gate gentle ghost giant gift giraffe girl give glass glove glue goat gold good goose grape grass gray great green grill ground group grow guess guitar gum',
  'h': 'hair half hall hammer hand happy harbor hat head heart heat heavy hello helmet help hen hero hide high hill hippo hobby hole holiday home honey hook hop horse hospital hot hotel house hug huge human hungry hunt hurry',
  'i': 'ice icicle idea idle igloo image inch index ink inn insect inside invent iron island itch ivory ivy',
  'j': 'jacket jam jar jaw jeans jelly jet jewel job jog join joke journey joy judge juice jump jungle junk',
  'k': 'kangaroo keep kettle key kick kid kind king kiss kitchen kite kitten knee knife knight knock knot koala',
  'l': 'ladder lady lake lamb lamp land large laugh lava lawn leaf learn left leg lemon letter library light lime line lion lip list little lizard lock log long loud love lucky lunch',
  'm': 'machine magic magnet mail make mango map marble market mask match meal meat melon metal milk mirror money monkey month moon morning mother mountain mouse mouth mud muffin music',
  'n': 'nail name napkin narrow nature near neck needle nest net never new news nice night nine noise noodle north nose note number nurse nut',
  'o': 'oak oar oasis ocean octopus office oil old olive onion open orange orbit order ostrich otter oven over owl own oyster',
  'p': 'page paint pan panda paper parent park parrot party pasta peach pear pen pencil penguin people pepper piano picnic picture pie pig pillow pilot pink pizza planet plant plate play plum pocket pond pony pool potato puppy purple puzzle',
  'q': 'quack quarter queen question quick quiet quilt quiz',
  'r': 'rabbit race radio rain rainbow rake rat read red rice ride ring river road robot rock rocket roof room root rope rose round row ruby rug ruler run',
  's': 'sad salad salt sand sandwich school scissors sea seed shadow shark sheep shell ship shirt shoe shop silver sing sister skate sky sleep slide smile snail snake snow soap sock sofa soup spider spoon star stone storm sugar summer sun swim',
  't': 'table tail tank taxi tea teacher teeth tent thumb ticket tiger time tired toast today toe tomato tongue tooth top towel tower town toy train tree truck tulip turtle twin',
  'u': 'ugly umbrella uncle under uniform unit until upon upset urban usual',
  'v': 'vacuum valley van vase vegetable velvet very vest video village violin visit voice volcano vote',
  'w': 'wagon waist walk wall walrus wand warm wash watch water wave wax weather web week whale wheel whistle white wind window wing winter wolf wood word work worm',
  'x': 'xylophone xenon',
  'y': 'yacht yak yard yarn yawn year yell yellow yes yesterday yogurt yolk young yummy',
  'z': 'zebra zero zigzag zip zipper zone zoo zoom',
};

/// Common words starting with [letter].
List<String> commonWordsFor(String letter) => (_byLetter[letter] ?? '').split(' ').where((w) => w.isNotEmpty).toList();

/// Every common word.
final List<String> commonWords = [for (final l in _byLetter.keys) ...commonWordsFor(l)];

/// Common words of exactly [length] letters.
List<String> commonWordsOfLength(int length) => commonWords.where((w) => w.length == length).toList();
