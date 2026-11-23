/// A word to spell and the picture that hints at it.
class SpellWord {
  const SpellWord(this.word, this.emoji);
  final String word;
  final String emoji;
}

enum SpellLanguage { english, malay }

extension SpellLanguageName on SpellLanguage {
  String get label => switch (this) { SpellLanguage.english => 'English', SpellLanguage.malay => 'Bahasa Melayu' };
}

const List<SpellWord> englishWords = [
  // 3 letters
  SpellWord('cat', '🐱'), SpellWord('dog', '🐶'), SpellWord('sun', '☀️'), SpellWord('bus', '🚌'),
  SpellWord('egg', '🥚'), SpellWord('key', '🔑'), SpellWord('pig', '🐷'), SpellWord('cow', '🐮'),
  SpellWord('bee', '🐝'), SpellWord('owl', '🦉'), SpellWord('ant', '🐜'), SpellWord('hat', '🎩'),
  SpellWord('bed', '🛏️'), SpellWord('car', '🚗'), SpellWord('fox', '🦊'), SpellWord('cup', '🥤'),
  // 4 letters
  SpellWord('fish', '🐟'), SpellWord('frog', '🐸'), SpellWord('duck', '🦆'), SpellWord('bear', '🐻'),
  SpellWord('lion', '🦁'), SpellWord('cake', '🎂'), SpellWord('moon', '🌙'), SpellWord('star', '⭐'),
  SpellWord('tree', '🌳'), SpellWord('boat', '⛵'), SpellWord('ball', '⚽'), SpellWord('book', '📖'),
  SpellWord('milk', '🥛'), SpellWord('bell', '🔔'), SpellWord('kite', '🪁'), SpellWord('corn', '🌽'),
  SpellWord('crab', '🦀'), SpellWord('shoe', '👟'), SpellWord('drum', '🥁'), SpellWord('fire', '🔥'),
  // 5 letters
  SpellWord('apple', '🍎'), SpellWord('horse', '🐴'), SpellWord('tiger', '🐯'), SpellWord('snake', '🐍'),
  SpellWord('whale', '🐋'), SpellWord('mouse', '🐭'), SpellWord('sheep', '🐑'), SpellWord('zebra', '🦓'),
  SpellWord('house', '🏠'), SpellWord('train', '🚆'), SpellWord('clock', '⏰'), SpellWord('bread', '🍞'),
  SpellWord('pizza', '🍕'), SpellWord('grape', '🍇'), SpellWord('lemon', '🍋'), SpellWord('robot', '🤖'),
  SpellWord('piano', '🎹'), SpellWord('camel', '🐫'), SpellWord('chair', '🪑'), SpellWord('truck', '🚚'),
  // 6 letters
  SpellWord('rabbit', '🐰'), SpellWord('monkey', '🐒'), SpellWord('turtle', '🐢'), SpellWord('rocket', '🚀'),
  SpellWord('banana', '🍌'), SpellWord('carrot', '🥕'), SpellWord('flower', '🌸'), SpellWord('guitar', '🎸'),
  SpellWord('pencil', '✏️'), SpellWord('orange', '🍊'), SpellWord('dragon', '🐉'), SpellWord('spider', '🕷️'),
  SpellWord('cheese', '🧀'), SpellWord('candle', '🕯️'), SpellWord('castle', '🏰'), SpellWord('parrot', '🦜'),
  // 7+ letters
  SpellWord('penguin', '🐧'), SpellWord('elephant', '🐘'), SpellWord('giraffe', '🦒'), SpellWord('octopus', '🐙'),
  SpellWord('rainbow', '🌈'), SpellWord('dolphin', '🐬'), SpellWord('umbrella', '☂️'), SpellWord('butterfly', '🦋'),
  SpellWord('strawberry', '🍓'), SpellWord('pineapple', '🍍'), SpellWord('crocodile', '🐊'), SpellWord('sandwich', '🥪'),
  SpellWord('hamburger', '🍔'), SpellWord('snowman', '⛄'), SpellWord('volcano', '🌋'), SpellWord('airplane', '✈️'),
  SpellWord('bicycle', '🚲'), SpellWord('telephone', '☎️'), SpellWord('chicken', '🐔'), SpellWord('mushroom', '🍄'),
];

const List<SpellWord> malayWords = [
  // 3 letters
  SpellWord('api', '🔥'), SpellWord('air', '💧'), SpellWord('bas', '🚌'), SpellWord('kek', '🎂'),
  SpellWord('jam', '⏰'), SpellWord('bot', '⛵'),
  // 4 letters
  SpellWord('ikan', '🐟'), SpellWord('ayam', '🐔'), SpellWord('bola', '⚽'), SpellWord('buku', '📖'),
  SpellWord('susu', '🥛'), SpellWord('epal', '🍎'), SpellWord('kuda', '🐴'), SpellWord('ular', '🐍'),
  SpellWord('roti', '🍞'), SpellWord('itik', '🦆'), SpellWord('topi', '🎩'), SpellWord('nasi', '🍚'),
  SpellWord('awan', '☁️'), SpellWord('oren', '🍊'), SpellWord('dram', '🥁'), SpellWord('lori', '🚚'),
  // 5 letters
  SpellWord('bulan', '🌙'), SpellWord('pokok', '🌳'), SpellWord('rumah', '🏠'), SpellWord('kapal', '🚢'),
  SpellWord('hujan', '🌧️'), SpellWord('tikus', '🐭'), SpellWord('lembu', '🐮'), SpellWord('katak', '🐸'),
  SpellWord('telur', '🥚'), SpellWord('kunci', '🔑'), SpellWord('katil', '🛏️'), SpellWord('singa', '🦁'),
  SpellWord('bunga', '🌸'), SpellWord('gajah', '🐘'), SpellWord('penyu', '🐢'), SpellWord('roket', '🚀'),
  SpellWord('nanas', '🍍'), SpellWord('gitar', '🎸'), SpellWord('buaya', '🐊'), SpellWord('arnab', '🐰'),
  SpellWord('cawan', '☕'), SpellWord('ketam', '🦀'), SpellWord('kasut', '👟'), SpellWord('limau', '🍋'),
  // 6 letters
  SpellWord('kucing', '🐱'), SpellWord('kereta', '🚗'), SpellWord('pisang', '🍌'), SpellWord('monyet', '🐒'),
  SpellWord('kerusi', '🪑'), SpellWord('anggur', '🍇'), SpellWord('payung', '☂️'), SpellWord('pensel', '✏️'),
  SpellWord('sotong', '🐙'), SpellWord('jagung', '🌽'), SpellWord('loceng', '🔔'), SpellWord('gunung', '⛰️'),
  SpellWord('lebah', '🐝'), SpellWord('burung', '🐦'),
  // 7+ letters
  SpellWord('bintang', '⭐'), SpellWord('harimau', '🐯'), SpellWord('kambing', '🐐'), SpellWord('beruang', '🐻'),
  SpellWord('matahari', '☀️'), SpellWord('pelangi', '🌈'), SpellWord('basikal', '🚲'), SpellWord('zirafah', '🦒'),
  SpellWord('tembikai', '🍉'), SpellWord('cendawan', '🍄'), SpellWord('keretapi', '🚆'),
];
