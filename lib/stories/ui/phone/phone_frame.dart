import 'package:flutter/material.dart';

import '../../engine/story_runner.dart';

/// Phone colours.
class PhoneColors {
  static const Color body = Color(0xFF0E0E12);
  static const Color screen = Color(0xFF15161C);
  static const Color bar = Color(0xFF1E2029);
  static const Color mine = Color(0xFF2F6FED);
  static const Color theirs = Color(0xFF2A2C36);
  static const Color text = Color(0xFFEDEDF2);
  static const Color dim = Color(0xFF9A9CA8);
  static const Color alert = Color(0xFFE5484D);
}

/// The story time shown on the phone's status bar, from the chapter card.
String phoneTime(StoryRunner runner) {
  final label = runner.chapter.timeLabel;
  if (label == null) return '—';
  return label.split(' · ').first;
}

/// A phone drawn around [child]: rounded body, notch and status bar. On
/// big screens it stays phone-sized in the middle.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child, required this.time, this.title, this.onBack, this.trailing});

  final Widget child;
  final String time;
  final String? title;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xEE000000),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: PhoneColors.body, borderRadius: BorderRadius.circular(36), border: Border.all(color: const Color(0xFF34343C), width: 2)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Material(
                  color: PhoneColors.screen,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 30,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(width: 90, height: 22, decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12))),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              child: Row(
                                children: [
                                  Text(time, style: const TextStyle(color: PhoneColors.text, fontWeight: FontWeight.w700, fontSize: 13)),
                                  const Spacer(),
                                  const Icon(Icons.signal_cellular_alt, color: PhoneColors.text, size: 14),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.battery_5_bar, color: PhoneColors.text, size: 14),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (title != null)
                        Container(
                          color: PhoneColors.bar,
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          child: Row(
                            children: [
                              IconButton(
                                key: const Key('phone_back'),
                                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                                icon: const Icon(Icons.arrow_back_ios_new, color: PhoneColors.text, size: 18),
                              ),
                              Expanded(
                                child: Text(title!, overflow: TextOverflow.ellipsis, style: const TextStyle(color: PhoneColors.text, fontWeight: FontWeight.w800, fontSize: 17)),
                              ),
                              ?trailing,
                            ],
                          ),
                        ),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
