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

  static const String warning = 'Contains murder, horror themes and jump scares.';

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

  Future<void> _play({required bool fresh}) async {
    Sound.play(Sfx.thunder, volume: 0.7);
    var p = fresh ? null : _saved;
    if (fresh) await ProgressStore.clear(_id);
    p ??= CaseProgress()..jumpScares = _jumpScares;
    final runner = StoryRunner(widget.story, p, onSave: (x) => ProgressStore.save(_id, x));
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
                    child: const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: StoryColors.ember),
                        SizedBox(width: 10),
                        Expanded(child: Text(CaseIntro.warning, style: TextStyle(color: StoryColors.bone, fontWeight: FontWeight.w700))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text('Jump scares', style: TextStyle(color: StoryColors.bone, fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                        Switch(value: _jumpScares, activeThumbColor: StoryColors.ember, onChanged: _setScares),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  if (_loaded && _hasProgress) ...[
                    _BigButton(label: 'Continue', filled: true, onTap: () => _play(fresh: false)),
                    const SizedBox(height: 12),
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
  const _BigButton({required this.label, required this.onTap, this.filled = false});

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
