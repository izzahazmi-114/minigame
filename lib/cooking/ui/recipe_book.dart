import 'package:flutter/material.dart';

import '../../services/sound.dart';
import '../art/foods.dart';
import '../cooking_registry.dart';
import '../engine/cook_data.dart';
import '../engine/cook_progress.dart';
import '../engine/cook_runner.dart';
import 'chapter_screen.dart';
import 'cook_theme.dart';

/// The Cooking tab: Nenek's recipe book, one page per dish. Finished dishes
/// show their stars and Nenek's note; the next one can be started; later
/// ones wait behind a "?" until the one before is done.
class RecipeBook extends StatefulWidget {
  const RecipeBook({super.key, this.story});

  /// Defaults to the first registered story.
  final CookStory Function()? story;

  @override
  State<RecipeBook> createState() => _RecipeBookState();
}

class _RecipeBookState extends State<RecipeBook> {
  late final CookStory _story = (widget.story ?? allCookStories.first)();
  CookProgress? _progress;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await CookProgressStore.load(_story.id);
    if (mounted) setState(() => _progress = p);
  }

  Future<void> _open(int chapter) async {
    final p = _progress;
    if (p == null) return;
    Sound.play(Sfx.select, volume: 0.6);
    final runner = CookRunner(_story, p);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ChapterScreen(runner: runner, chapterIndex: chapter)));
    await _load();
  }

  String _note(CookChapter c) => c.beats.whereType<PlateUpBeat>().map((b) => b.note).lastOrNull ?? '';

  @override
  Widget build(BuildContext context) {
    final p = _progress;
    if (p == null) return const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: CookColors.gold)));
    final chapters = _story.chapters;
    final total = chapters.fold(0, (s, c) => s + (p.of(c.id).bestStars ?? 0));
    final allDone = chapters.every((c) => p.of(c.id).finished);
    final runner = CookRunner(_story, p, save: (_) async {});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Cover(title: _story.title, total: total, max: chapters.length * 3),
        const SizedBox(height: 14),
        for (var i = 0; i < chapters.length; i++) ...[
          _page(i, chapters[i], p.of(chapters[i].id), runner.unlocked(i)),
          const SizedBox(height: 12),
        ],
        if (allDone) _ClosingPage(note: _story.closingNote),
      ],
    );
  }

  Widget _page(int i, CookChapter c, ChapterProgress cp, bool unlocked) {
    if (!unlocked) {
      return _Page(
        key: Key('cook_locked_$i'),
        number: i + 1,
        title: '?',
        faded: true,
        dish: null,
        child: const Text('Finish the dish before this one to turn the page.', style: TextStyle(color: Color(0x994A3426))),
      );
    }
    if (cp.finished) {
      final stars = cp.bestStars!;
      return _Page(
        number: i + 1,
        title: c.title,
        dish: c.dish,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${'★' * stars}${'☆' * (3 - stars)}', style: const TextStyle(color: CookColors.gold, fontSize: 22)),
            Text(_note(c), style: const TextStyle(color: CookColors.ink, fontStyle: FontStyle.italic)),
            const SizedBox(height: 8),
            OutlinedButton(key: Key('cook_again_$i'), onPressed: () => _open(i), child: const Text('Cook again')),
          ],
        ),
      );
    }
    return _Page(
      number: i + 1,
      title: c.title,
      dish: c.dish,
      highlight: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cook this next', style: TextStyle(color: CookColors.ink, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('cook_start'),
            onPressed: () => _open(i),
            style: FilledButton.styleFrom(backgroundColor: CookColors.leaf),
            child: Text(cp.resume > 0 ? 'Continue' : 'Start', style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.title, required this.total, required this.max});

  final String title;
  final int total;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: const Color(0xFFB0476B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF2B33D), width: 3),
        boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 12, offset: Offset(0, 5))],
      ),
      child: Column(
        children: [
          const Icon(Icons.menu_book_rounded, color: Color(0xFFFFE6B8), size: 40),
          const SizedBox(height: 6),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('★ $total / $max', style: const TextStyle(color: Color(0xFFFFE6B8), fontSize: 16, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({super.key, required this.number, required this.title, required this.dish, required this.child, this.faded = false, this.highlight = false});

  final int number;
  final String title;
  final FoodId? dish;
  final Widget child;
  final bool faded;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: faded ? 0.6 : 1,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CookColors.cream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: highlight ? CookColors.leaf : const Color(0xFFE2CFAF), width: highlight ? 3 : 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 72,
              height: 72,
              child: dish == null ? const Center(child: Icon(Icons.lock_rounded, color: Color(0x884A3426), size: 32)) : CustomPaint(painter: _DishPainter(dish!)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Page $number', style: const TextStyle(color: Color(0x994A3426), fontSize: 12, fontWeight: FontWeight.w700)),
                  Text(title, style: const TextStyle(color: CookColors.ink, fontSize: 19, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  child,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClosingPage extends StatelessWidget {
  const _ClosingPage({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('cook_closing'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: CookColors.sepia, borderRadius: BorderRadius.circular(14)),
      child: Text(note, textAlign: TextAlign.center, style: const TextStyle(color: CookColors.ink, fontSize: 16, fontStyle: FontStyle.italic, height: 1.5)),
    );
  }
}

class _DishPainter extends CustomPainter {
  _DishPainter(this.dish);

  final FoodId dish;

  @override
  void paint(Canvas canvas, Size size) => drawFood(canvas, dish, Offset.zero & size);

  @override
  bool shouldRepaint(_DishPainter old) => old.dish != dish;
}
