import 'dart:math';

import 'package:flutter/material.dart';

/// The language a word is written in.
enum CardLang { english, malay }

/// The language picked on the category screen. Mixed draws from both lists.
enum LangPick { english, malay, mixed }

extension LangPickInfo on LangPick {
  String get title => switch (this) {
    LangPick.english => 'English',
    LangPick.malay => 'Malay',
    LangPick.mixed => 'Mixed',
  };

  List<CardLang> get langs => switch (this) {
    LangPick.english => const [CardLang.english],
    LangPick.malay => const [CardLang.malay],
    LangPick.mixed => CardLang.values,
  };
}

enum ClueCategory { animals, home, food, places, jobs, actions }

extension ClueCategoryInfo on ClueCategory {
  String get title => switch (this) {
    ClueCategory.animals => 'Animals',
    ClueCategory.home => 'Things at Home',
    ClueCategory.food => 'Food',
    ClueCategory.places => 'Places',
    ClueCategory.jobs => 'Jobs',
    ClueCategory.actions => 'Actions',
  };

  IconData get icon => switch (this) {
    ClueCategory.animals => Icons.pets,
    ClueCategory.home => Icons.chair,
    ClueCategory.food => Icons.restaurant,
    ClueCategory.places => Icons.place,
    ClueCategory.jobs => Icons.work,
    ClueCategory.actions => Icons.directions_run,
  };
}

/// One word card: the word and the category it came from.
class ClueCard {
  const ClueCard(this.word, this.category);

  final String word;
  final ClueCategory category;

  @override
  bool operator ==(Object other) => other is ClueCard && other.word == word && other.category == category;

  @override
  int get hashCode => Object.hash(word, category);

  @override
  String toString() => '$word (${category.title})';
}

const Map<CardLang, Map<ClueCategory, List<String>>> clueWords = {
  CardLang.english: {
    ClueCategory.animals: [
      'Cat', 'Dog', 'Elephant', 'Tiger', 'Monkey', 'Chicken', 'Cow', 'Goat',
      'Duck', 'Fish', 'Snake', 'Crocodile', 'Frog', 'Butterfly', 'Rabbit', 'Horse',
      'Lion', 'Giraffe', 'Zebra', 'Penguin', 'Turtle', 'Owl', 'Bee', 'Ant',
      'Mosquito', 'Shark', 'Dolphin', 'Orangutan', 'Hornbill', 'Mouse Deer', 'Kangaroo', 'Panda',
    ],
    ClueCategory.home: [
      'Chair', 'Table', 'Bed', 'Pillow', 'Blanket', 'Television', 'Fan', 'Fridge',
      'Spoon', 'Fork', 'Plate', 'Cup', 'Kettle', 'Rice Cooker', 'Mirror', 'Toothbrush',
      'Towel', 'Door', 'Window', 'Clock', 'Lamp', 'Sofa', 'Broom', 'Bucket',
      'Umbrella', 'Key', 'Remote Control', 'Washing Machine', 'Iron', 'Comb', 'Slippers', 'Phone Charger',
    ],
    ClueCategory.food: [
      'Nasi Lemak', 'Roti Canai', 'Satay', 'Durian', 'Rambutan', 'Mango', 'Banana', 'Watermelon',
      'Ice Cream', 'Cake', 'Pizza', 'Burger', 'Fried Chicken', 'Noodles', 'Bread', 'Egg',
      'Rice', 'Teh Tarik', 'Milo', 'Cendol', 'Laksa', 'Kuih', 'Chocolate', 'Popcorn',
      'Apple', 'Orange', 'Coconut', 'Curry', 'Soup', 'Sandwich', 'Biscuit', 'Pineapple',
    ],
    ClueCategory.places: [
      'School', 'Hospital', 'Beach', 'Airport', 'Mosque', 'Temple', 'Church', 'Library',
      'Zoo', 'Park', 'Night Market', 'Kopitiam', 'Mamak Stall', 'Shopping Mall', 'Cinema', 'Bank',
      'Post Office', 'Police Station', 'Fire Station', 'Petrol Station', 'Train Station', 'Bus Stop', 'Hotel', 'Playground',
      'Swimming Pool', 'Waterfall', 'Mountain', 'Island', 'Farm', 'Supermarket', 'Kitchen', 'Bathroom',
    ],
    ClueCategory.jobs: [
      'Teacher', 'Doctor', 'Nurse', 'Police Officer', 'Firefighter', 'Chef', 'Pilot', 'Farmer',
      'Fisherman', 'Driver', 'Dentist', 'Soldier', 'Singer', 'Barber', 'Postman', 'Mechanic',
      'Engineer', 'Artist', 'Photographer', 'Cashier', 'Waiter', 'Tailor', 'Baker', 'Builder',
      'Lawyer', 'Scientist', 'Astronaut', 'Footballer', 'Gardener', 'Security Guard', 'Vet', 'Ice Cream Seller',
    ],
    ClueCategory.actions: [
      'Swimming', 'Running', 'Sleeping', 'Dancing', 'Singing', 'Cooking', 'Jumping', 'Reading',
      'Writing', 'Crying', 'Laughing', 'Eating', 'Drinking', 'Brushing Teeth', 'Clapping', 'Sneezing',
      'Fishing', 'Cycling', 'Driving', 'Painting', 'Climbing', 'Sweeping', 'Washing Clothes', 'Praying',
      'Skipping', 'Waving', 'Whistling', 'Yawning', 'Kicking', 'Throwing', 'Flying a Kite', 'Taking a Photo',
    ],
  },
  CardLang.malay: {
    ClueCategory.animals: [
      'Kucing', 'Anjing', 'Gajah', 'Harimau', 'Monyet', 'Ayam', 'Lembu', 'Kambing',
      'Itik', 'Ikan', 'Ular', 'Buaya', 'Katak', 'Rama-rama', 'Arnab', 'Kuda',
      'Singa', 'Zirafah', 'Kuda Belang', 'Penguin', 'Penyu', 'Burung Hantu', 'Lebah', 'Semut',
      'Nyamuk', 'Jerung', 'Ikan Lumba-lumba', 'Orang Utan', 'Kenyalang', 'Kancil', 'Kanggaru', 'Panda',
    ],
    ClueCategory.home: [
      'Kerusi', 'Meja', 'Katil', 'Bantal', 'Selimut', 'Televisyen', 'Kipas', 'Peti Ais',
      'Sudu', 'Garpu', 'Pinggan', 'Cawan', 'Cerek', 'Periuk Nasi', 'Cermin', 'Berus Gigi',
      'Tuala', 'Pintu', 'Tingkap', 'Jam', 'Lampu', 'Sofa', 'Penyapu', 'Baldi',
      'Payung', 'Kunci', 'Alat Kawalan Jauh', 'Mesin Basuh', 'Seterika', 'Sikat', 'Selipar', 'Bantal Peluk',
    ],
    ClueCategory.food: [
      'Nasi Lemak', 'Roti Canai', 'Sate', 'Durian', 'Rambutan', 'Mangga', 'Pisang', 'Tembikai',
      'Aiskrim', 'Kek', 'Piza', 'Burger', 'Ayam Goreng', 'Mi', 'Roti', 'Telur',
      'Nasi', 'Teh Tarik', 'Milo', 'Cendol', 'Laksa', 'Kuih', 'Coklat', 'Bertih Jagung',
      'Epal', 'Oren', 'Kelapa', 'Kari', 'Sup', 'Roti Sandwic', 'Biskut', 'Nanas',
    ],
    ClueCategory.places: [
      'Sekolah', 'Hospital', 'Pantai', 'Lapangan Terbang', 'Masjid', 'Kuil', 'Gereja', 'Perpustakaan',
      'Zoo', 'Taman', 'Pasar Malam', 'Kopitiam', 'Kedai Mamak', 'Pusat Membeli-belah', 'Pawagam', 'Bank',
      'Pejabat Pos', 'Balai Polis', 'Balai Bomba', 'Stesen Minyak', 'Stesen Kereta Api', 'Perhentian Bas', 'Hotel', 'Taman Permainan',
      'Kolam Renang', 'Air Terjun', 'Gunung', 'Pulau', 'Ladang', 'Pasar Raya', 'Dapur', 'Bilik Air',
    ],
    ClueCategory.jobs: [
      'Guru', 'Doktor', 'Jururawat', 'Polis', 'Ahli Bomba', 'Tukang Masak', 'Juruterbang', 'Petani',
      'Nelayan', 'Pemandu', 'Doktor Gigi', 'Askar', 'Penyanyi', 'Tukang Gunting', 'Posmen', 'Mekanik',
      'Jurutera', 'Pelukis', 'Jurugambar', 'Juruwang', 'Pelayan', 'Tukang Jahit', 'Pembuat Roti', 'Tukang Bina',
      'Peguam', 'Saintis', 'Angkasawan', 'Pemain Bola', 'Tukang Kebun', 'Pengawal Keselamatan', 'Doktor Haiwan', 'Penjual Aiskrim',
    ],
    ClueCategory.actions: [
      'Berenang', 'Berlari', 'Tidur', 'Menari', 'Menyanyi', 'Memasak', 'Melompat', 'Membaca',
      'Menulis', 'Menangis', 'Ketawa', 'Makan', 'Minum', 'Gosok Gigi', 'Bertepuk Tangan', 'Bersin',
      'Memancing', 'Berbasikal', 'Memandu', 'Melukis', 'Memanjat', 'Menyapu', 'Membasuh Baju', 'Berdoa',
      'Lompat Tali', 'Melambai', 'Bersiul', 'Menguap', 'Menendang', 'Membaling', 'Main Layang-layang', 'Ambil Gambar',
    ],
  },
};

/// Deals word cards without repeats until the chosen pool runs out, then
/// reshuffles that pool.
class ClueDeck {
  ClueDeck({Random? rng}) : _rng = rng ?? Random();

  final Random _rng;
  final Set<ClueCard> _used = {};

  ClueCard next(LangPick lang, Set<ClueCategory> cats) {
    final pool = {
      for (final l in lang.langs)
        for (final c in cats) ...clueWords[l]![c]!.map((w) => ClueCard(w, c)),
    };
    var fresh = pool.where((c) => !_used.contains(c)).toList();
    if (fresh.isEmpty) {
      _used.removeAll(pool);
      fresh = pool.toList();
    }
    final pick = fresh[_rng.nextInt(fresh.length)];
    _used.add(pick);
    return pick;
  }
}
