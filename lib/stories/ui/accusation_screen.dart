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

  /// The second part's suspect and evidence, when the case has one.
  String? suspect2;
  final Map<AccuseSlot, String> slots2 = {};

  /// Lines being played after an accusation, and what comes after them.
  List<Line>? _scene;
  int _line = 0;
  VoidCallback? _afterScene;
  bool _showResult = false;
  bool _badEnding = false;

  AccusePart? get _second => story.accusation.second;

  bool get ready =>
      suspect != null &&
      AccuseSlot.values.every(slots.containsKey) &&
      (_second == null || (suspect2 != null && _second!.accepted.keys.every(slots2.containsKey)));

  void choose(String id) {
    Sound.play(Sfx.select, volume: 0.5);
    setState(() => suspect = id);
  }

  void fill(AccuseSlot slot, String evidenceId) => setState(() => slots[slot] = evidenceId);

  void chooseSecond(String id) {
    Sound.play(Sfx.select, volume: 0.5);
    setState(() => suspect2 = id);
  }

  void fillSecond(AccuseSlot slot, String evidenceId) => setState(() => slots2[slot] = evidenceId);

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
    final outcome = runner.accuse(who, Map.of(slots), secondSuspect: suspect2, secondEvidence: Map.of(slots2));
    final a = story.accusation;
    switch (outcome) {
      case AccuseOutcome.solved:
        Sound.play(Sfx.thunder);
        _play([...runner.confessionNow, ...runner.epilogueNow], () {
          Sound.play(Sfx.win);
          setState(() => _showResult = true);
        });
      case AccuseOutcome.badEnding:
        Sound.play(Sfx.heartbeat);
        setState(() => _badEnding = true);
        _play(a.badEnding ?? const [], () => setState(() {}));
      case AccuseOutcome.wrongSuspect:
        Sound.play(Sfx.heartbeat);
        final firstWrong = who != a.killerId;
        _play([...?(firstWrong ? a.wrongSuspect[who] : _second?.wrongSuspect[suspect2]), const Line('The killer is still among us. Think again.')], () => setState(() {}));
      case AccuseOutcome.weakEvidence:
        Sound.play(Sfx.heartbeat);
        _play([...a.weakEvidence, const Line('Your proof is not strong enough. Look at your evidence again.')], () => setState(() {}));
    }
  }

  Future<void> _pick(AccuseSlot slot, {bool second = false}) async {
    final found = [for (final e in story.evidence) if (runner.progress.evidence.contains(e.id)) e];
    final title = _titleOf(slot, second);
    final question = _promptOf(slot, second);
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
    if (picked != null) second ? fillSecond(slot, picked) : fill(slot, picked);
  }

  String _titleOf(AccuseSlot slot, bool second) => second ? (_second!.slotTitles[slot] ?? defaultSlotTitles[slot]!) : runner.slotTitleNow(slot);

  String _promptOf(AccuseSlot slot, bool second) => (second ? _second!.slotPrompts[slot] : story.accuseSlotPrompts[slot]) ?? defaultSlotPrompts[slot]!;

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
              if (_showResult) _result() else if (_badEnding) _ending() else _board(),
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
            Expanded(
              child: Text(story.accuseQuestion, style: const TextStyle(color: StoryColors.bone, fontSize: 22, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _suspectRow(suspect, choose, ''),
        const SizedBox(height: 18),
        for (final slot in AccuseSlot.values) _slot(slot),
        if (_second case final part?) ...[
          const SizedBox(height: 14),
          Text(part.question, style: const TextStyle(color: StoryColors.bone, fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          _suspectRow(suspect2, chooseSecond, '2'),
          const SizedBox(height: 18),
          for (final slot in part.accepted.keys) _slot(slot, second: true),
        ],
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

  Widget _suspectRow(String? picked, void Function(String) onChoose, String tag) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final s in story.suspects)
          GestureDetector(
            key: Key('suspect${tag}_${s.id}'),
            onTap: () => onChoose(s.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 108,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: picked == s.id ? StoryColors.blood.withValues(alpha: 0.45) : Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: picked == s.id ? StoryColors.ember : Colors.white12, width: picked == s.id ? 2 : 1),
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
    );
  }

  Widget _slot(AccuseSlot slot, {bool second = false}) {
    final title = _titleOf(slot, second);
    final question = _promptOf(slot, second);
    final chosen = (second ? slots2 : slots)[slot];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: Key('slot${second ? '2' : ''}_${slot.name}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => _pick(slot, second: second),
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

  Widget _ending() {
    final back = story.accusation.badEndingBack;
    return Container(
      color: Colors.black,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.gavel, color: StoryColors.blood, size: 72),
              const SizedBox(height: 28),
              if (_scene == null)
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                    key: const Key('back_to_accuse'),
                    style: FilledButton.styleFrom(backgroundColor: StoryColors.blood, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
                    onPressed: () => setState(() => _badEnding = false),
                    child: Text(back, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: StoryColors.bone)),
                  ),
                ),
            ],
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
            if (runner.hasOtherPath && story.accusation.otherPathLine != null) ...[
              const SizedBox(height: 12),
              Text(story.accusation.otherPathLine!, textAlign: TextAlign.center, style: const TextStyle(color: StoryColors.ember, fontStyle: FontStyle.italic)),
            ],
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
