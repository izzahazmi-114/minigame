import 'package:flutter/material.dart';

import '../../services/sound.dart';
import '../engine/case_data.dart';
import '../engine/rating.dart';
import '../engine/story_runner.dart';
import 'dialogue_box.dart';
import 'portraits.dart';
import 'story_theme.dart';

/// Opens the accusation full screen.
Future<void> openAccusation(BuildContext context, StoryRunner runner) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AccusationScreen(runner: runner)));

const Map<AccuseSlot, (String, String)> _slotText = {
  AccuseSlot.motive: ('Motive', 'Why did they do it?'),
  AccuseSlot.means: ('Means', 'How did they do it?'),
  AccuseSlot.opportunity: ('Opportunity', 'How could they be there?'),
  AccuseSlot.ghost: ('The Ghost Explained', 'How was the pontianak faked?'),
};

/// Name the killer and prove it: one suspect, four pieces of evidence.
class AccusationScreen extends StatefulWidget {
  const AccusationScreen({super.key, required this.runner});

  final StoryRunner runner;

  @override
  State<AccusationScreen> createState() => AccusationScreenState();
}

class AccusationScreenState extends State<AccusationScreen> {
  StoryRunner get runner => widget.runner;
  StoryCase get story => runner.story;

  String? suspect;
  final Map<AccuseSlot, String> slots = {};

  /// Lines being played after an accusation, and what comes after them.
  List<Line>? _scene;
  int _line = 0;
  VoidCallback? _afterScene;
  bool _showResult = false;

  bool get ready => suspect != null && AccuseSlot.values.every(slots.containsKey);

  void choose(String id) {
    Sound.play(Sfx.select, volume: 0.5);
    setState(() => suspect = id);
  }

  void fill(AccuseSlot slot, String evidenceId) => setState(() => slots[slot] = evidenceId);

  void _play(List<Line> lines, VoidCallback then) {
    if (lines.isEmpty) {
      then();
      return;
    }
    setState(() {
      _scene = lines;
      _line = 0;
      _afterScene = then;
    });
  }

  void _nextLine() {
    final scene = _scene;
    if (scene == null) return;
    Sound.play(Sfx.paper, volume: 0.25);
    if (_line < scene.length - 1) {
      setState(() => _line++);
    } else {
      final then = _afterScene;
      setState(() {
        _scene = null;
        _afterScene = null;
      });
      then?.call();
    }
  }

  void accuse() {
    final who = suspect;
    if (!ready || who == null) return;
    final outcome = runner.accuse(who, Map.of(slots));
    final a = story.accusation;
    switch (outcome) {
      case AccuseOutcome.solved:
        Sound.play(Sfx.thunder);
        _play([...a.confession, ...a.epilogue], () {
          Sound.play(Sfx.win);
          setState(() => _showResult = true);
        });
      case AccuseOutcome.wrongSuspect:
        Sound.play(Sfx.heartbeat);
        _play([...?a.wrongSuspect[who], const Line('The killer is still among us. Think again.')], () => setState(() {}));
      case AccuseOutcome.weakEvidence:
        Sound.play(Sfx.heartbeat);
        _play([...a.weakEvidence, const Line('Your proof is not strong enough. Look at your evidence again.')], () => setState(() {}));
    }
  }

  Future<void> _pick(AccuseSlot slot) async {
    final found = [for (final e in story.evidence) if (runner.progress.evidence.contains(e.id)) e];
    final (title, question) = _slotText[slot]!;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: StoryColors.panel,
      isScrollControlled: true,
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.75,
        child: Column(
          children: [
            const SizedBox(height: 14),
            Text(title, style: const TextStyle(color: StoryColors.ember, fontSize: 20, fontWeight: FontWeight.w900)),
            Text(question, style: const TextStyle(color: Colors.white60)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  for (final e in found)
                    ListTile(
                      key: Key('pick_${e.id}'),
                      title: Text(e.name, style: const TextStyle(color: StoryColors.bone, fontWeight: FontWeight.w800)),
                      subtitle: Text(e.description, style: const TextStyle(color: Colors.white60)),
                      onTap: () => Navigator.of(ctx).pop(e.id),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null) fill(slot, picked);
  }

  @override
  Widget build(BuildContext context) {
    final scene = _scene;
    return Scaffold(
      backgroundColor: StoryColors.ink,
      body: Container(
        decoration: const BoxDecoration(gradient: StoryColors.background),
        child: SafeArea(
          child: Stack(
            children: [
              if (_showResult) _result() else _board(),
              if (scene != null) ...[
                Container(color: const Color(0xCC000000)),
                DialogueBox(story: story, lines: scene, index: _line, onNext: _nextLine),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _board() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            IconButton(onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back, color: Colors.white70)),
            const Expanded(
              child: Text('Who killed Tan Sri Harun?', style: TextStyle(color: StoryColors.bone, fontSize: 22, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final s in story.suspects)
              GestureDetector(
                key: Key('suspect_${s.id}'),
                onTap: () => choose(s.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 108,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: suspect == s.id ? StoryColors.blood.withValues(alpha: 0.45) : Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: suspect == s.id ? StoryColors.ember : Colors.white12, width: suspect == s.id ? 2 : 1),
                  ),
                  child: Column(
                    children: [
                      SizedBox(width: 72, height: 72, child: CustomPaint(painter: PortraitPainter(s.color, s.id))),
                      const SizedBox(height: 6),
                      Text(s.name, textAlign: TextAlign.center, style: TextStyle(color: s.color, fontWeight: FontWeight.w800, fontSize: 13)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        for (final slot in AccuseSlot.values) _slot(slot),
        const SizedBox(height: 12),
        SizedBox(
          height: 56,
          child: FilledButton(
            key: const Key('accuse'),
            style: FilledButton.styleFrom(backgroundColor: StoryColors.blood, disabledBackgroundColor: Colors.white10, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
            onPressed: ready ? accuse : null,
            child: Text(
              suspect == null ? 'Choose a suspect' : (ready ? 'Accuse ${story.suspect(suspect!).name}' : 'Fill every piece of proof'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: StoryColors.bone),
            ),
          ),
        ),
      ],
    );
  }

  Widget _slot(AccuseSlot slot) {
    final (title, question) = _slotText[slot]!;
    final chosen = slots[slot];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: Key('slot_${slot.name}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => _pick(slot),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(color: StoryColors.ember, fontWeight: FontWeight.w900)),
                      Text(chosen == null ? question : story.ev(chosen).name, style: TextStyle(color: chosen == null ? Colors.white54 : StoryColors.bone, fontSize: 15)),
                    ],
                  ),
                ),
                Icon(chosen == null ? Icons.add_circle_outline : Icons.check_circle, color: chosen == null ? Colors.white38 : StoryColors.ember),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _result() {
    final p = runner.progress;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('CASE CLOSED', style: TextStyle(color: StoryColors.ember, letterSpacing: 4, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            Text(story.title, textAlign: TextAlign.center, style: const TextStyle(color: StoryColors.bone, fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 24),
            const Icon(Icons.workspace_premium, color: Color(0xFFFFD27F), size: 64),
            Text(detectiveRating(p), style: const TextStyle(color: Color(0xFFFFD27F), fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Text('Hints used: ${p.totalHints}    Wrong accusations: ${p.wrongAccusations}', style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: StoryColors.blood, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Back to cases', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: StoryColors.bone)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
