import 'package:flutter/material.dart';

import 'werewolf_style.dart';
import 'werewolf_theme.dart';

/// The rule book: how to play, and every role the game has, in the game's
/// own words. It shows nothing about the current game, so the host can open
/// it in front of everyone at any time.
class RulesScreen extends StatelessWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = WThemeScope.of(context);
    return Scaffold(
      backgroundColor: t.nightSky.first,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(t.rulesTitle, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
      // The sky runs behind the app bar, so its moon sits in the bar's
      // corner instead of over the page; the content starts below the bar.
      extendBodyBehindAppBar: true,
      body: WSky(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: kToolbarHeight),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                _heading('How to play', t.highlight),
                for (final (head, text) in t.howToPlay) _paragraph(head, text, t.highlight),
                const SizedBox(height: 12),
                _heading('The roles', t.highlight),
                for (final (name, team, roles) in t.roleGroups) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 6),
                    child: Text(
                      name,
                      style: TextStyle(color: t.teamTextColor(team), fontSize: 19, fontWeight: FontWeight.w900),
                    ),
                  ),
                  for (final r in roles)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RolePicture(role: r, height: 84),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.roleTitle(r),
                                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  t.roleRules[r] ?? t.rolePower(r),
                                  style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.35),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 16),
                Text(
                  t.rolesNote,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 14, fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(String text, Color color) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 6),
    child: Text(text, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w900)),
  );

  Widget _paragraph(String head, String text, Color color) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(head, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(text, style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.35)),
      ],
    ),
  );
}
