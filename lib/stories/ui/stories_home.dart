import 'package:flutter/material.dart';

import '../../services/sound.dart';
import '../engine/case_data.dart';
import '../engine/case_progress.dart';
import '../story_registry.dart';
import 'case_intro.dart';
import 'story_theme.dart';

/// The list of mystery cases, shown when the home switch is on
/// "Mystery Stories".
class StoriesHome extends StatefulWidget {
  StoriesHome({super.key, List<StoryCase Function()>? cases}) : cases = cases ?? allCases;

  final List<StoryCase Function()> cases;

  @override
  State<StoriesHome> createState() => _StoriesHomeState();
}

class _StoriesHomeState extends State<StoriesHome> {
  late final List<StoryCase> _cases = [for (final c in widget.cases) c()];
  final Map<String, CaseProgress?> _progress = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final c in _cases) {
      final p = await ProgressStore.load(c.id);
      if (!mounted) return;
      setState(() => _progress[c.id] = p);
    }
  }

  Future<void> _open(StoryCase c) async {
    Sound.play(Sfx.creak, volume: 0.6);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CaseIntro(story: c)));
    _load();
  }

  String _status(StoryCase c) {
    final p = _progress[c.id];
    if (p == null) return 'New case';
    if (p.finished) return 'Solved';
    return 'Chapter ${p.chapter + 1} of ${c.chapters.length}';
  }

  @override
  Widget build(BuildContext context) {
    // On the home screen this sits inside a ListView and simply grows. Given
    // a fixed height of its own, it scrolls, so a long case list never
    // overflows a small phone.
    return LayoutBuilder(
      builder: (context, box) => box.hasBoundedHeight ? SingleChildScrollView(padding: const EdgeInsets.symmetric(vertical: 16), child: _list()) : _list(),
    );
  }

  Widget _list() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Solve the mystery. Trust no one.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 15, fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 16),
        for (final c in _cases) ...[
          _CaseCard(title: c.title, tagline: c.tagline, status: _status(c), onTap: () => _open(c)),
          const SizedBox(height: 14),
        ],
        const _CaseCard(title: 'More cases coming…', tagline: 'New places. New ghosts. New killers.', status: 'Locked', locked: true),
      ],
    );
  }
}

class _CaseCard extends StatelessWidget {
  const _CaseCard({required this.title, required this.tagline, required this.status, this.onTap, this.locked = false});

  final String title;
  final String tagline;
  final String status;
  final VoidCallback? onTap;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: locked ? const [Color(0xFF241A1C), Color(0xFF151012)] : const [Color(0xFF4A0F14), Color(0xFF140A0C)],
            ),
            border: Border.all(color: locked ? Colors.white12 : StoryColors.ember.withValues(alpha: 0.5)),
            boxShadow: locked ? null : [BoxShadow(color: StoryColors.blood.withValues(alpha: 0.45), blurRadius: 24)],
          ),
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(locked ? Icons.lock_outline : Icons.search, color: locked ? Colors.white30 : StoryColors.ember, size: 40),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(color: locked ? Colors.white54 : StoryColors.bone, fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(tagline, style: TextStyle(color: locked ? Colors.white30 : Colors.white70, fontSize: 13)),
                    const SizedBox(height: 10),
                    Text(status, style: TextStyle(color: locked ? Colors.white30 : StoryColors.ember, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
