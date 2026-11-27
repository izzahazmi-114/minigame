import 'package:flutter/material.dart';

import '../../services/sound.dart';
import '../art/foods.dart';
import '../engine/cook_data.dart';
import '../engine/cook_runner.dart';
import '../moves/cook_move.dart';
import 'cook_dialogue.dart';
import 'cook_step_screen.dart';
import 'cook_theme.dart';
import 'memory_card.dart';
import 'plate_up.dart';

/// Plays one chapter: talk, memories and cooking steps in order, then the
/// plate-up. Returns to the recipe book when the dish is done.
class ChapterScreen extends StatefulWidget {
  const ChapterScreen({super.key, required this.runner, required this.chapterIndex, this.buildGame = buildMove});

  final CookRunner runner;
  final int chapterIndex;
  final MoveBuilder buildGame;

  @override
  State<ChapterScreen> createState() => _ChapterScreenState();
}

class _ChapterScreenState extends State<ChapterScreen> {
  int _line = 0;
  int _beatSeen = -1;

  CookRunner get _r => widget.runner;

  @override
  void initState() {
    super.initState();
    _r.open(widget.chapterIndex);
    _r.addListener(_changed);
    Sound.loop(Sfx.kampung, volume: 0.25);
  }

  @override
  void dispose() {
    _r.removeListener(_changed);
    Sound.stopLoops();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    if (_r.chapterDone) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {});
  }

  Future<void> _cook() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CookStepScreen(runner: _r, buildGame: widget.buildGame)));
  }

  void _nextLine(TalkBeat b) {
    if (_line + 1 < b.lines.length) {
      setState(() => _line++);
    } else {
      _r.next();
    }
  }

  @override
  Widget build(BuildContext context) {
    final beat = _r.beat;
    if (_beatSeen != _r.beatIndex) {
      _beatSeen = _r.beatIndex;
      _line = 0;
    }
    if (beat is PlateUpBeat) {
      return PlateUpView(dish: beat.dish, stars: _r.stars, note: beat.note, onDone: _r.next);
    }
    return Scaffold(
      backgroundColor: CookColors.cream,
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: KitchenPainter())),
          SafeArea(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(key: const Key('chapter_back'), onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back_rounded, color: CookColors.ink)),
                    Expanded(
                      child: Text(
                        _r.chapter.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: CookColors.ink, fontSize: 20, fontWeight: FontWeight.w900),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                ),
                Expanded(
                  child: switch (beat) {
                    TalkBeat() => CookDialogueBox(lines: beat.lines, index: _line, onNext: () => _nextLine(beat)),
                    MemoryBeat() => MemoryCard(key: ValueKey(_r.beatIndex), beat: beat, paint: _r.story.paintMemory, onDone: _r.next),
                    CookBeat() => _StepCard(beat: beat, onGo: _cook),
                    PlateUpBeat() => const SizedBox(),
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Before each cooking step: what you're about to do, and a button to go.
class _StepCard extends StatelessWidget {
  const _StepCard({required this.beat, required this.onGo});

  final CookBeat beat;
  final VoidCallback onGo;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: 110, height: 110, child: CustomPaint(painter: _FoodPainter(beat.spec.food))),
              const SizedBox(height: 12),
              Text(beat.spec.instruction, textAlign: TextAlign.center, style: const TextStyle(color: CookColors.ink, fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('cook_go'),
                onPressed: onGo,
                style: FilledButton.styleFrom(backgroundColor: CookColors.leaf, padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14)),
                child: const Text("Let's cook!", style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FoodPainter extends CustomPainter {
  _FoodPainter(this.food);

  final FoodId food;

  @override
  void paint(Canvas canvas, Size size) => drawFood(canvas, food, Offset.zero & size);

  @override
  bool shouldRepaint(_FoodPainter old) => old.food != food;
}

/// Nenek's kitchen behind the talking: wooden walls, a window onto the
/// kampung, a shelf of jars and the stove.
class KitchenPainter extends CustomPainter {
  const KitchenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE9C9A0));
    final plank = Paint()
      ..color = const Color(0x22704020)
      ..strokeWidth = 2;
    for (var x = 0.0; x < w; x += 46) {
      canvas.drawLine(Offset(x, 0), Offset(x, h * 0.62), plank);
    }
    // Window with sky, a coconut tree and the sun.
    final win = Rect.fromLTWH(w * 0.12, h * 0.12, w * 0.42, h * 0.24);
    canvas.drawRect(win, Paint()..color = const Color(0xFFBFE6F5));
    canvas.drawCircle(win.topRight.translate(-w * 0.07, h * 0.05), w * 0.04, Paint()..color = const Color(0xFFFFE08A));
    canvas.drawLine(win.bottomLeft.translate(w * 0.1, 0), win.topLeft.translate(w * 0.14, h * 0.07), Paint()
      ..color = const Color(0xFF8A5A33)
      ..strokeWidth = 6);
    for (var i = 0; i < 5; i++) {
      final top = win.topLeft.translate(w * 0.14, h * 0.07);
      canvas.drawLine(top, top + Offset((i - 2) * w * 0.04, h * 0.03 + (i % 2) * h * 0.01), Paint()
        ..color = const Color(0xFF4E9A4B)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round);
    }
    canvas.drawRect(
      win,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = const Color(0xFF8A5A33),
    );
    // Shelf with jars.
    final shelfY = h * 0.2;
    canvas.drawRect(Rect.fromLTWH(w * 0.62, shelfY, w * 0.32, 8), Paint()..color = const Color(0xFF8A5A33));
    const jars = [Color(0xFFD93B30), Color(0xFFF2B33D), Color(0xFF6DBE5A)];
    for (var i = 0; i < 3; i++) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.64 + i * w * 0.1, shelfY - h * 0.06, w * 0.07, h * 0.06), const Radius.circular(6)), Paint()..color = jars[i].withValues(alpha: 0.8));
    }
    // Counter.
    canvas.drawRect(Rect.fromLTWH(0, h * 0.62, w, h * 0.38), Paint()..color = const Color(0xFFC98B55));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.62, w, 10), Paint()..color = const Color(0xFF8A5A33));
  }

  @override
  bool shouldRepaint(KitchenPainter old) => false;
}
