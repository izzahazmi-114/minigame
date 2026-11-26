import 'package:flutter/material.dart';

import '../../services/sound.dart';
import '../engine/case_data.dart';
import '../engine/case_progress.dart';
import '../engine/story_runner.dart';
import 'case_screen.dart';
import 'story_theme.dart';

/// Builds the screen that plays a case. Swappable for tests.
Widget Function(StoryRunner runner) caseScreenBuilder = (runner) => CaseScreen(runner: runner);

/// The page before a case: the content warning, the jump-scare switch,
/// and Continue / Start again.
class CaseIntro extends StatefulWidget {
  const CaseIntro({super.key, required this.story});

  final StoryCase story;

  @override
  State<CaseIntro> createState() => _CaseIntroState();
}

class _CaseIntroState extends State<CaseIntro> {
  CaseProgress? _saved;
  bool _loaded = false;
  bool _jumpScares = true;

  String get _id => widget.story.id;

  bool get _hasProgress {
    final p = _saved;
    return p != null && (p.chapter > 0 || p.step > 0 || p.evidence.isNotEmpty || p.finished);
  }

  /// The label of the replay button, if a replay is on offer.
  String? get _replayLabel {
    final p = _saved;
    if (p == null || p.snapshot == null || p.pathsSolved.isEmpty) return null;
    for (final ch in widget.story.chapters) {
      for (var s in ch.steps) {
        while (s is OnlyIf) {
          s = s.step;
        }
        if (s is ChoiceStep && s.decidesPath) return s.replayLabel;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await ProgressStore.load(_id);
    if (!mounted) return;
    setState(() {
      _saved = p;
      _jumpScares = p?.jumpScares ?? true;
      _loaded = true;
    });
  }

  Future<void> _setScares(bool on) async {
    setState(() => _jumpScares = on);
    final p = _saved ?? CaseProgress();
    p.jumpScares = on;
    _saved = p;
    await ProgressStore.save(_id, p);
  }

  Future<void> _play({required bool fresh, bool replay = false}) async {
    Sound.play(Sfx.thunder, volume: 0.7);
    var p = fresh ? null : _saved;
    final old = _saved;
    if (fresh) await ProgressStore.clear(_id);
    p ??= CaseProgress()..jumpScares = _jumpScares;
    // Starting again keeps the solved paths, the best rating and the replay point.
    if (fresh && old != null && (old.pathsSolved.isNotEmpty || old.bestRating != null || old.snapshot != null)) {
      p
        ..pathsSolved.addAll(old.pathsSolved)
        ..bestRating = old.bestRating
        ..snapshot = old.snapshot;
      await ProgressStore.save(_id, p);
    }
    final runner = StoryRunner(widget.story, p, onSave: (x) => ProgressStore.save(_id, x));
    if (replay) runner.replayFromChoice();
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => caseScreenBuilder(runner)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: StoryColors.background),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back, color: Colors.white70)),
                  ),
                  const SizedBox(height: 20),
                  const Icon(Icons.search, color: StoryColors.ember, size: 64),
                  const SizedBox(height: 12),
                  Text(widget.story.title, textAlign: TextAlign.center, style: const TextStyle(color: StoryColors.bone, fontSize: 32, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  Text(widget.story.tagline, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 16, fontStyle: FontStyle.italic)),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: StoryColors.blood.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: StoryColors.ember.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: StoryColors.ember),
                        const SizedBox(width: 10),
                        Expanded(child: Text(widget.story.contentWarning, style: const TextStyle(color: StoryColors.bone, fontWeight: FontWeight.w700))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(widget.story.shockLabel, style: const TextStyle(color: StoryColors.bone, fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                        Switch(value: _jumpScares, activeThumbColor: StoryColors.ember, onChanged: _setScares),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  if (_loaded && _hasProgress) ...[
                    _BigButton(label: 'Continue', filled: true, onTap: () => _play(fresh: false)),
                    const SizedBox(height: 12),
                    if (_replayLabel case final label?) ...[
                      _BigButton(key: const Key('replay_from_choice'), label: label, onTap: () => _play(fresh: false, replay: true)),
                      const SizedBox(height: 12),
                    ],
                    _BigButton(label: 'Start again', onTap: () => _play(fresh: true)),
                  ] else if (_loaded)
                    _BigButton(label: 'Start case', filled: true, onTap: () => _play(fresh: false)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({super.key, required this.label, required this.onTap, this.filled = false});

  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: filled
          ? FilledButton(
              style: FilledButton.styleFrom(backgroundColor: StoryColors.blood, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
              onPressed: onTap,
              child: Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: StoryColors.bone)),
            )
          : OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: StoryColors.ember),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
              ),
              onPressed: onTap,
              child: Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: StoryColors.bone)),
            ),
    );
  }
}
