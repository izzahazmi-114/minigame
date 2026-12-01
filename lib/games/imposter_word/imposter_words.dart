import 'dart:math';

/// The language a word pair is written in.
enum WordLang { english, malay }

/// The language picked in setup. Mixed draws pairs from both lists.
enum LangChoice { english, malay, mixed }

extension LangChoiceInfo on LangChoice {
  String get title => switch (this) {
    LangChoice.english => 'English',
    LangChoice.malay => 'Malay',
    LangChoice.mixed => 'Mixed',
  };

  List<WordLang> get langs => switch (this) {
    LangChoice.english => const [WordLang.english],
    LangChoice.malay => const [WordLang.malay],
    LangChoice.mixed => WordLang.values,
  };
}

enum Pack { food, places, animals, home, raya }

extension PackInfo on Pack {
  String get title => switch (this) {
    Pack.food => 'Food',
    Pack.places => 'Places',
    Pack.animals => 'Animals',
    Pack.home => 'Things at Home',
    Pack.raya => 'Raya',
  };
}

/// Two words that are close but not the same thing.
class WordPair {
  const WordPair(this.a, this.b);

  final String a;
  final String b;

  @override
  String toString() => '$a / $b';
}

const Map<WordLang, Map<Pack, List<WordPair>>> wordPairs = {
  WordLang.english: {
    Pack.food: [
      WordPair('Nasi Lemak', 'Nasi Kerabu'),
      WordPair('Roti Canai', 'Murtabak'),
      WordPair('Satay', 'Chicken Wings'),
      WordPair('Laksa', 'Mee Curry'),
      WordPair('Teh Tarik', 'Milo'),
      WordPair('Durian', 'Jackfruit'),
      WordPair('Pizza', 'Burger'),
      WordPair('Ice Cream', 'Cendol'),
      WordPair('Fried Rice', 'Fried Noodles'),
      WordPair('Cake', 'Cupcake'),
      WordPair('Mango', 'Papaya'),
      WordPair('Coffee', 'Tea'),
      WordPair('Chocolate', 'Candy'),
      WordPair('Egg', 'Chicken'),
      WordPair('Watermelon', 'Honeydew'),
    ],
    Pack.places: [
      WordPair('Beach', 'Lake'),
      WordPair('School', 'University'),
      WordPair('Hospital', 'Clinic'),
      WordPair('Airport', 'Train Station'),
      WordPair('Night Market', 'Shopping Mall'),
      WordPair('Mamak Stall', 'Food Court'),
      WordPair('Library', 'Bookshop'),
      WordPair('Cinema', 'Theatre'),
      WordPair('Mosque', 'Surau'),
      WordPair('Zoo', 'Bird Park'),
      WordPair('Hotel', 'Homestay'),
      WordPair('Petrol Station', 'Car Wash'),
      WordPair('Waterfall', 'River'),
      WordPair('Playground', 'Park'),
      WordPair('Bank', 'Post Office'),
    ],
    Pack.animals: [
      WordPair('Cat', 'Tiger'),
      WordPair('Dog', 'Wolf'),
      WordPair('Chicken', 'Duck'),
      WordPair('Cow', 'Goat'),
      WordPair('Monkey', 'Orangutan'),
      WordPair('Crocodile', 'Lizard'),
      WordPair('Shark', 'Dolphin'),
      WordPair('Butterfly', 'Moth'),
      WordPair('Mosquito', 'Fly'),
      WordPair('Elephant', 'Rhino'),
      WordPair('Snake', 'Worm'),
      WordPair('Eagle', 'Owl'),
      WordPair('Rabbit', 'Hamster'),
      WordPair('Frog', 'Turtle'),
      WordPair('Ant', 'Cockroach'),
    ],
    Pack.home: [
      WordPair('Pillow', 'Blanket'),
      WordPair('Sofa', 'Bed'),
      WordPair('Fridge', 'Freezer'),
      WordPair('Fan', 'Air Conditioner'),
      WordPair('Spoon', 'Fork'),
      WordPair('Toothbrush', 'Comb'),
      WordPair('Television', 'Laptop'),
      WordPair('Mirror', 'Window'),
      WordPair('Broom', 'Mop'),
      WordPair('Cup', 'Bowl'),
      WordPair('Washing Machine', 'Dishwasher'),
      WordPair('Rice Cooker', 'Kettle'),
      WordPair('Door', 'Gate'),
      WordPair('Clock', 'Calendar'),
      WordPair('Soap', 'Shampoo'),
    ],
    Pack.raya: [
      WordPair('Ketupat', 'Lemang'),
      WordPair('Rendang', 'Curry'),
      WordPair('Green Packet', 'Gift'),
      WordPair('Baju Melayu', 'Baju Kurung'),
      WordPair('Pelita', 'Fireworks'),
      WordPair('Open House', 'Wedding'),
      WordPair('Balik Kampung', 'Holiday Trip'),
      WordPair('Raya Cookies', 'Kuih Lapis'),
      WordPair('Songkok', 'Hat'),
      WordPair('Takbir', 'Nasyid'),
      WordPair('Fasting', 'Diet'),
      WordPair('Bazaar Ramadan', 'Night Market'),
      WordPair('Sampin', 'Sarong'),
      WordPair('Dodol', 'Wajik'),
      WordPair('Bubur Lambuk', 'Porridge'),
    ],
  },
  WordLang.malay: {
    Pack.food: [
      WordPair('Nasi Lemak', 'Nasi Kerabu'),
      WordPair('Roti Canai', 'Roti Jala'),
      WordPair('Sate', 'Ayam Goreng'),
      WordPair('Laksa', 'Mi Kari'),
      WordPair('Teh Tarik', 'Kopi'),
      WordPair('Durian', 'Cempedak'),
      WordPair('Pisang Goreng', 'Keledek Goreng'),
      WordPair('Cendol', 'Ais Kacang'),
      WordPair('Nasi Goreng', 'Mi Goreng'),
      WordPair('Kuih Lapis', 'Seri Muka'),
      WordPair('Mangga', 'Betik'),
      WordPair('Rambutan', 'Laici'),
      WordPair('Ikan Bakar', 'Ayam Bakar'),
      WordPair('Tembikai', 'Nanas'),
      WordPair('Karipap', 'Popia'),
    ],
    Pack.places: [
      WordPair('Pantai', 'Tasik'),
      WordPair('Sekolah', 'Universiti'),
      WordPair('Hospital', 'Klinik'),
      WordPair('Lapangan Terbang', 'Stesen Kereta Api'),
      WordPair('Pasar Malam', 'Pasar Raya'),
      WordPair('Kedai Mamak', 'Restoran'),
      WordPair('Perpustakaan', 'Kedai Buku'),
      WordPair('Pawagam', 'Dewan'),
      WordPair('Masjid', 'Surau'),
      WordPair('Zoo', 'Taman Burung'),
      WordPair('Hotel', 'Rumah Tumpangan'),
      WordPair('Stesen Minyak', 'Bengkel Kereta'),
      WordPair('Air Terjun', 'Sungai'),
      WordPair('Taman Permainan', 'Taman Rekreasi'),
      WordPair('Bank', 'Pejabat Pos'),
    ],
    Pack.animals: [
      WordPair('Kucing', 'Harimau'),
      WordPair('Anjing', 'Serigala'),
      WordPair('Ayam', 'Itik'),
      WordPair('Lembu', 'Kambing'),
      WordPair('Monyet', 'Orang Utan'),
      WordPair('Buaya', 'Biawak'),
      WordPair('Jerung', 'Ikan Lumba-lumba'),
      WordPair('Rama-rama', 'Kupu-kupu'),
      WordPair('Nyamuk', 'Lalat'),
      WordPair('Gajah', 'Badak'),
      WordPair('Ular', 'Cacing'),
      WordPair('Helang', 'Burung Hantu'),
      WordPair('Arnab', 'Tikus'),
      WordPair('Katak', 'Penyu'),
      WordPair('Semut', 'Lipas'),
    ],
    Pack.home: [
      WordPair('Bantal', 'Selimut'),
      WordPair('Sofa', 'Katil'),
      WordPair('Peti Sejuk', 'Ketuhar'),
      WordPair('Kipas', 'Penghawa Dingin'),
      WordPair('Sudu', 'Garpu'),
      WordPair('Berus Gigi', 'Sikat'),
      WordPair('Televisyen', 'Komputer'),
      WordPair('Cermin', 'Tingkap'),
      WordPair('Penyapu', 'Mop'),
      WordPair('Cawan', 'Mangkuk'),
      WordPair('Mesin Basuh', 'Seterika'),
      WordPair('Periuk Nasi', 'Cerek'),
      WordPair('Pintu', 'Pagar'),
      WordPair('Jam', 'Kalendar'),
      WordPair('Sabun', 'Syampu'),
    ],
    Pack.raya: [
      WordPair('Ketupat', 'Lemang'),
      WordPair('Rendang', 'Kari'),
      WordPair('Duit Raya', 'Hadiah'),
      WordPair('Baju Melayu', 'Baju Kurung'),
      WordPair('Pelita', 'Bunga Api'),
      WordPair('Rumah Terbuka', 'Kenduri Kahwin'),
      WordPair('Balik Kampung', 'Bercuti'),
      WordPair('Kuih Raya', 'Kuih Lapis'),
      WordPair('Songkok', 'Kopiah'),
      WordPair('Takbir', 'Nasyid'),
      WordPair('Puasa', 'Diet'),
      WordPair('Bazar Ramadan', 'Pasar Malam'),
      WordPair('Sampin', 'Kain Pelikat'),
      WordPair('Dodol', 'Wajik'),
      WordPair('Bubur Lambuk', 'Bubur Ayam'),
    ],
  },
};

/// Deals word pairs without repeats until the chosen packs run out.
class PairDeck {
  PairDeck({Random? rng}) : _rng = rng ?? Random();

  final Random _rng;
  final Set<WordPair> _used = {};

  WordPair next(LangChoice lang, Set<Pack> packs) {
    final pool = [
      for (final l in lang.langs)
        for (final p in packs) ...wordPairs[l]![p]!,
    ];
    var fresh = pool.where((p) => !_used.contains(p)).toList();
    if (fresh.isEmpty) {
      _used.removeAll(pool);
      fresh = pool;
    }
    final pick = fresh[_rng.nextInt(fresh.length)];
    _used.add(pick);
    return pick;
  }
}
