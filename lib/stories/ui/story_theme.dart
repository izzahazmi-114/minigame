import 'package:flutter/material.dart';

/// Colours shared by the Mystery Stories screens: deep red on black.
class StoryColors {
  static const Color blood = Color(0xFF8E1B1B);
  static const Color ember = Color(0xFFE05A47);
  static const Color bone = Color(0xFFEDE4D3);
  static const Color ink = Color(0xFF0B0708);
  static const Color panel = Color(0xFF1A1012);
  static const LinearGradient background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1C0D10), Color(0xFF0B0708)],
  );
}
