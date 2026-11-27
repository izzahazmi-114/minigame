import '../engine/cook_data.dart';
import 'ch1_milo.dart';
import 'ch2_onde.dart';
import 'ch3_roti.dart';
import 'ch4_nasi_lemak.dart';
import 'ch5_rendang.dart';
import 'memory_art.dart';

/// Nenek's Recipe Book: a school holiday in Nenek's kampung kitchen, one
/// dish and one memory per chapter, ending with the Hari Raya feast.
CookStory buildNenekStory() => const CookStory(
  id: 'nenek',
  title: "Nenek's Recipe Book",
  chapters: [chapterMilo, chapterOnde, chapterRoti, chapterNasiLemak, chapterRendang],
  paintMemory: paintNenekMemory,
  closingNote:
      'Untuk cucu Nenek,\n\n'
      'These recipes were my Mak\'s, then mine, and now they are yours. '
      'You will spill some santan and burn some rendang. Nenek did too. '
      'That is how you learn.\n\n'
      'Cook them for the people you love, and give the first glass away.\n\n'
      'Sayang selalu,\nNenek',
);
