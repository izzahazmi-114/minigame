import 'package:flutter/material.dart';

import '../engine/case_data.dart';
import '../engine/story_runner.dart';
import 'portraits.dart';
import 'story_theme.dart';

/// The detective's notebook: evidence found, the suspects, and the story
/// so far.
class NotebookSheet extends StatelessWidget {
  const NotebookSheet({super.key, required this.runner});

  final StoryRunner runner;

  static Future<void> show(BuildContext context, StoryRunner runner) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: StoryColors.panel,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => FractionallySizedBox(
          heightFactor: 0.85,
          child: NotebookSheet(runner: runner),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final story = runner.story;
    final p = runner.progress;
    // Evidence in the order found isn't stored, so list by case order,
    // newest-looking first.
    final found = [
      for (final e in story.evidence.reversed)
        if (p.evidence.contains(e.id)) e,
    ];
    final lies = [
      for (final e in found)
        if (e.kind == EvidenceKind.lie) e,
    ];
    final pastChapters = story.chapters
        .take(p.finished ? story.chapters.length : p.chapter)
        .toList();
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (runner.step case final ExploreStep ex when ex.objective != null)
            Padding(
              key: const Key('notebook_objective'),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.flag, size: 16, color: StoryColors.ember),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Current objective',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          ex.objective!,
                          style: const TextStyle(
                            color: StoryColors.bone,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const TabBar(
            labelColor: StoryColors.bone,
            unselectedLabelColor: Colors.white38,
            indicatorColor: StoryColors.ember,
            tabs: [
              Tab(text: 'Evidence'),
              Tab(text: 'Suspects'),
              Tab(text: 'Case so far'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                found.isEmpty
                    ? const _Empty(
                        'Nothing yet. Search the rooms with your torch.',
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [for (final e in found) _EvidenceTile(e)],
                      ),
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final s in story.suspects)
                      _SuspectTile(s, [
                        for (final l in lies)
                          if (l.about.contains(s.id)) l,
                      ]),
                  ],
                ),
                pastChapters.isEmpty
                    ? _Empty(
                        'Chapter ${p.chapter + 1}: ${runner.chapter.title}. The night has only begun.',
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          for (var i = 0; i < pastChapters.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Chapter ${i + 1}: ${pastChapters[i].title}',
                                    style: const TextStyle(
                                      color: StoryColors.ember,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    pastChapters[i].recap,
                                    style: const TextStyle(
                                      color: StoryColors.bone,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white54,
          fontStyle: FontStyle.italic,
        ),
      ),
    ),
  );
}

class _EvidenceTile extends StatelessWidget {
  const _EvidenceTile(this.e);
  final Evidence e;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (e.kind) {
      EvidenceKind.item => (
        Icons.inventory_2_outlined,
        const Color(0xFFD7B37A),
      ),
      EvidenceKind.fact => (Icons.lightbulb_outline, const Color(0xFF9FC5E8)),
      EvidenceKind.lie => (Icons.gpp_bad_outlined, StoryColors.ember),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.name,
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  e.description,
                  style: const TextStyle(color: StoryColors.bone, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SuspectTile extends StatelessWidget {
  const _SuspectTile(this.s, this.lies);
  final Suspect s;
  final List<Evidence> lies;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 56,
          height: 56,
          child: CustomPaint(painter: PortraitPainter(s.color, s.id)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.name,
                style: TextStyle(
                  color: s.color,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              Text(
                s.role,
                style: const TextStyle(color: Colors.white60, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                s.profile,
                style: const TextStyle(color: StoryColors.bone, height: 1.3),
              ),
              for (final l in lies)
                Text(
                  '✗ Caught lying: ${l.description}',
                  style: const TextStyle(color: StoryColors.ember, height: 1.3),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
