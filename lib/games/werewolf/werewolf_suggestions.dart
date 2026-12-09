import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'werewolf_logic.dart';
import 'werewolf_style.dart';
import 'werewolf_theme.dart';

/// One card in a block: a role, how many play it, and whether this is the
/// first size it is suggested at.
class SuggestionCard {
  const SuggestionCard(this.role, this.count, {this.isNew = false});

  final Role role;

  /// "×2", or a range for villagers across the block: "×2–5".
  final String count;
  final bool isNew;
}

/// Group sizes [first]–[last] that share one suggested set of roles.
class SuggestionBand {
  const SuggestionBand(this.first, this.last, this.cards);

  final int first;
  final int last;
  final List<SuggestionCard> cards;

  String get label => first == last ? '$first' : '$first–$last';
  bool contains(int players) => players >= first && players <= last;
}

/// The theme's suggestions from [minPlayers] to [maxPlayers], with sizes
/// that have the same roles and werewolf count in one block.
List<SuggestionBand> suggestionBands(WTheme theme) {
  Set<Role> rolesOf(RoleSetup s) => {...s.wolfSpecials, ...s.specials};
  bool same(RoleSetup a, RoleSetup b) => a.wolves == b.wolves && setEquals(rolesOf(a), rolesOf(b));
  int villagers(int n) => theme.suggest(n).roles(n).where((r) => r == Role.villager).length;
  String range(int a, int b) => a == b ? '×$a' : '×$a–$b';

  final bands = <SuggestionBand>[];
  Set<Role> before = rolesOf(theme.suggest(minPlayers));
  var first = minPlayers;
  for (var n = minPlayers; n <= maxPlayers; n++) {
    final s = theme.suggest(n);
    if (n < maxPlayers && same(s, theme.suggest(n + 1))) continue;
    final roles = rolesOf(s);
    final plain = s.wolves - s.wolfSpecials.length;
    bands.add(SuggestionBand(first, n, [
      for (final r in s.wolfSpecials) SuggestionCard(r, '×1', isNew: !before.contains(r)),
      if (plain > 0) SuggestionCard(Role.werewolf, '×$plain'),
      for (final r in theme.toggles)
        if (s.specials.contains(r)) SuggestionCard(r, '×1', isNew: !before.contains(r)),
      SuggestionCard(Role.villager, range(villagers(first), villagers(n))),
    ]));
    before = roles;
    first = n + 1;
  }
  return bands;
}

/// The suggested roles for every group size, as card pictures. [players]
/// is the current group: its block glows and the page opens on it.
class SuggestionsScreen extends StatefulWidget {
  const SuggestionsScreen({super.key, this.players});

  final int? players;

  @override
  State<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends State<SuggestionsScreen> {
  final GlobalKey _here = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _here.currentContext;
      if (c != null) Scrollable.ensureVisible(c, alignment: 0.1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = WThemeScope.of(context);
    final players = widget.players;
    return Scaffold(
      backgroundColor: t.nightSky.first,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('🃏 Suggested roles', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      // The sky runs behind the app bar, so its moon sits in the bar's
      // corner instead of over the page; the content starts below the bar.
      extendBodyBehindAppBar: true,
      body: WSky(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: kToolbarHeight),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'A good mix of roles for each group size. You can still change any role in setup.',
                      style: TextStyle(color: Colors.white70, fontSize: 15),
                    ),
                    for (final b in suggestionBands(t))
                      _band(t, b, here: players != null && b.contains(players)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _band(WTheme t, SuggestionBand b, {required bool here}) {
    return Container(
      key: here ? _here : Key('ww_band_${b.first}'),
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: here ? Color.alphaBlend(t.highlight.withValues(alpha: 0.10), t.nightSky.last) : WColors.card,
        borderRadius: BorderRadius.circular(16),
        border: here ? Border.all(color: t.highlight, width: 2.5) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${b.label} players',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900),
                  ),
                ),
                if (here)
                  Flexible(
                    child: Text(
                      '✨ your group',
                      key: Key('ww_band_here_${b.first}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.highlight, fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                  ),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, box) {
              const gap = 6.0;
              final columns = (box.maxWidth / 85).floor().clamp(3, 8);
              final width = (box.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [for (final c in b.cards) _card(t, b, c, width)],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _card(WTheme t, SuggestionBand b, SuggestionCard c, double width) {
    final height = width / t.artAspect;
    return SizedBox(
      key: Key('ww_card_${b.first}_${c.role.name}'),
      width: width,
      height: height,
      child: Stack(
        children: [
          RolePicture(role: c.role, height: height),
          if (c.isNew)
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: t.highlight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'NEW',
                  style: TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1),
                ),
              ),
            ),
          Positioned(
            right: 4,
            bottom: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white54),
              ),
              child: Text(
                c.count,
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
