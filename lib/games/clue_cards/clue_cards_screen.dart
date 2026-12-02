import 'dart:math';

import 'package:flutter/material.dart';

import 'clue_style.dart';
import 'clue_words.dart';

/// A deck of word cards for two pairs taking turns giving clues.
class ClueCardsScreen extends StatefulWidget {
  const ClueCardsScreen({super.key, this.rng});

  /// Drives the deck's draws; tests pass a seeded one.
  final Random? rng;

  @override
  State<ClueCardsScreen> createState() => _ClueCardsScreenState();
}

class _ClueCardsScreenState extends State<ClueCardsScreen> {
  late final ClueDeck _deck = ClueDeck(rng: widget.rng);
  LangPick _lang = LangPick.english;

  /// The categories in play; null while on the category view.
  Set<ClueCategory>? _cats;
  ClueCard? _card;
  bool _showing = false;

  /// Whether the current card has been shown at least once.
  bool _seen = false;

  void _pick(Set<ClueCategory> cats) => setState(() {
    _cats = cats;
    _card = _deck.next(_lang, cats);
    _showing = false;
    _seen = false;
  });

  void _next() => setState(() {
    _card = _deck.next(_lang, _cats!);
    _showing = false;
    _seen = false;
  });

  void _backToCategories() => setState(() {
    if (_card != null && !_seen) _deck.putBack(_card!);
    _cats = null;
    _card = null;
    _showing = false;
  });

  @override
  Widget build(BuildContext context) {
    final inDeck = _cats != null;
    return PopScope(
      canPop: !inDeck,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToCategories();
      },
      child: Scaffold(
        backgroundColor: CColors.deep,
        appBar: AppBar(
          title: const Text('Clue Cards'),
          backgroundColor: CColors.deep,
          foregroundColor: CColors.cream,
          leading: inDeck ? BackButton(onPressed: _backToCategories) : null,
        ),
        body: SafeArea(
          child: !inDeck
              ? _categoryView()
              : _showing
              ? _cardView(_card!)
              : _hideView(),
        ),
      ),
    );
  }

  Widget _categoryView() {
    final tiles = <(String, IconData, Set<ClueCategory>)>[
      for (final c in ClueCategory.values) (c.title, c.icon, {c}),
      ('All mixed', Icons.shuffle, ClueCategory.values.toSet()),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Pick a category',
          textAlign: TextAlign.center,
          style: TextStyle(color: CColors.cream, fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            for (final l in LangPick.values)
              ChoiceChip(
                label: Text(l.title),
                selected: _lang == l,
                selectedColor: CColors.tealLight,
                onSelected: (_) => setState(() => _lang = l),
              ),
          ],
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.6,
          children: [
            for (final (title, icon, cats) in tiles)
              Material(
                color: CColors.card,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _pick(cats),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, color: CColors.tealLight, size: 32),
                          const SizedBox(height: 6),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: CColors.cream, fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _hideView() => _fitOrScroll(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.visibility_off, color: CColors.coral, size: 72),
        const SizedBox(height: 16),
        const Text(
          'Clue-givers only!',
          textAlign: TextAlign.center,
          style: TextStyle(color: CColors.cream, fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Guessers, look away',
          textAlign: TextAlign.center,
          style: TextStyle(color: CColors.tealLight, fontSize: 18),
        ),
        const SizedBox(height: 32),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: CColors.teal, padding: const EdgeInsets.all(18)),
          onPressed: () => setState(() => _showing = _seen = true),
          child: const Text('Tap to show', style: TextStyle(fontSize: 20)),
        ),
      ],
    ),
  );

  Widget _cardView(ClueCard card) => _fitOrScroll(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: CColors.card, borderRadius: BorderRadius.circular(24)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(card.category.icon, color: CColors.tealLight, size: 40),
                const SizedBox(height: 4),
                Text(card.category.title, style: const TextStyle(color: CColors.tealLight, fontSize: 18)),
                const SizedBox(height: 24),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    card.word,
                    key: const ValueKey('clue-word'),
                    style: const TextStyle(color: CColors.cream, fontSize: 44, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: CColors.cream,
                  side: const BorderSide(color: CColors.tealLight),
                  padding: const EdgeInsets.all(16),
                ),
                onPressed: () => setState(() => _showing = false),
                child: const Text('Hide', style: TextStyle(fontSize: 18)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: CColors.coral, padding: const EdgeInsets.all(16)),
                onPressed: _next,
                child: const Text('Next card', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  /// Fills the screen when there is room, and scrolls when the screen is too
  /// short (a phone turned sideways, or large system text).
  Widget _fitOrScroll({required EdgeInsetsGeometry padding, required Widget child}) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: IntrinsicHeight(
          child: Padding(padding: padding, child: child),
        ),
      ),
    ),
  );
}
