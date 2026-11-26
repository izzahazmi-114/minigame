import 'package:flutter/material.dart';

import '../../services/sound.dart';
import '../engine/case_data.dart';
import '../engine/case_progress.dart';
import '../story_registry.dart';
import 'case_file.dart';
import 'case_file_status.dart';
import 'case_intro.dart';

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
          style: TextStyle(color: Color(0x99F2E8D8), fontSize: 15, fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < _cases.length; i++) ...[
          CaseFolder(story: _cases[i], number: i + 1, status: caseFileStatus(_cases[i], _progress[_cases[i].id]), onOpen: () => _open(_cases[i])),
          const SizedBox(height: 22),
        ],
        SealedEnvelope(number: _cases.length + 1),
      ],
    );
  }
}
