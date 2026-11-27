import 'dart:ui';

import '../engine/cook_data.dart';

/// The main colour of each food, for fills, pastes and liquids.
Color foodColor(FoodId f) => switch (f) {
  FoodId.milo || FoodId.miloAis => const Color(0xFF6B3E26),
  FoodId.hotWater => const Color(0xFFBFE3F2),
  FoodId.condensedMilk || FoodId.santan || FoodId.coconut || FoodId.rice => const Color(0xFFFFF8EC),
  FoodId.ice || FoodId.glass => const Color(0xFFE6F6FF),
  FoodId.pandanDough || FoodId.pandanLeaf || FoodId.ondeOnde => const Color(0xFF6DBE5A),
  FoodId.gulaMelaka => const Color(0xFF8B4A1C),
  FoodId.rotiDough || FoodId.roti => const Color(0xFFF3D9A4),
  FoodId.dhal => const Color(0xFFE9A93A),
  FoodId.shallot => const Color(0xFFC9668A),
  FoodId.chilli || FoodId.sambal => const Color(0xFFD93B30),
  FoodId.ikanBilis => const Color(0xFFD9B26B),
  FoodId.cucumber => const Color(0xFF7DBE61),
  FoodId.egg => const Color(0xFFFFFFFF),
  FoodId.bananaLeaf => const Color(0xFF3F8F3A),
  FoodId.nasiLemak => const Color(0xFFFFF8EC),
  FoodId.lemongrass => const Color(0xFFD7E3A0),
  FoodId.ginger => const Color(0xFFE5C27C),
  FoodId.rempah => const Color(0xFFC4572E),
  FoodId.rendang => const Color(0xFF6E3219),
  FoodId.feast => const Color(0xFFF2B33D),
};
