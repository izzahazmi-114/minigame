import 'dart:math';
import 'dart:ui';

import '../../../services/sound.dart';
import '../puzzle_paint.dart';
import '../story_puzzle.dart';
import 'call_tagger_logic.dart';

/// A recording drawn as a waveform. Scrub or play through it, and tag each
/// sound at the moment you hear it. Every sound also shows as a caption, so
/// it works with the sound off.
class CallTaggerGame extends StoryPuzzleGame {
  CallTaggerGame(this.config) : tagger = CallTagger(config);

  final CallTaggerConfig config;
  final CallTagger tagger;
  bool playing = false;
  String _note = 'Scrub to a sound, then tag it';
  Color _noteColor = const Color(0x99EDE4D3);
  int? _shake;
  double _shakeUntil = 0;
  Picture? _wave;

  static const Rect panel = Rect.fromLTWH(-190, -230, 380, 150);
  static const Rect bar = Rect.fromLTWH(-190, -70, 380, 26);
  static const Rect playButton = Rect.fromLTWH(-190, -30, 76, 44);
  static const Rect _captionArea = Rect.fromLTWH(-104, -32, 294, 50);
  static const double _tagsTop = 40;
  static const double _tagH = 48;
  static const double _gap = 8;
  static const int _perRow = 4;

  /// How far behind a sound (world units) a touch still lands on it.
  static const double _snapReach = 14;

  Rect tagButton(int i) {
    const w = (380 - _gap * (_perRow - 1)) / _perRow;
    return Rect.fromLTWH(-190 + (i % _perRow) * (w + _gap), _tagsTop + (i ~/ _perRow) * (_tagH + _gap), w, _tagH);
  }

  double _x(double t) => panel.left + t / config.length * panel.width;
  double _timeAt(double x) => (x - panel.left) / panel.width * config.length;

  /// Where on the scrub bar the playhead sits at [t] seconds.
  Offset barPointAt(double t) => Offset(_x(t), bar.center.dy);

  /// The captions currently drawn: every sound the playhead has reached.
  List<String> get captionsShown => [for (final e in tagger.heard) e.caption];

  void _moveTo(double t) {
    final from = tagger.playhead;
    tagger.seek(t);
    // Only sounds you'd actually hear go by: playing, or a short scrub forwards.
    if (tagger.playhead > from && tagger.playhead - from < 3) {
      for (final e in tagger.crossed(from, tagger.playhead)) {
        if (e.sfx != null) Sound.play(e.sfx!, volume: 0.6);
      }
    }
  }

  /// Where a touch at [x] lands: on a sound you've just passed, if one is
  /// within a fingertip behind it, so an overshoot still counts. Never
  /// forwards to a sound you haven't heard yet.
  double _snap(double x) {
    final t = _timeAt(x).clamp(0, config.length).toDouble();
    CallEvent? best;
    for (final e in config.events) {
      final behind = _x(t) - _x(e.at);
      if (behind >= 0 && behind <= _snapReach && (best == null || e.at > best.at)) best = e;
    }
    return best?.at ?? t;
  }

  bool _onTimeline(Offset p) => panel.inflate(6).contains(p) || bar.inflate(10).contains(p);

  @override
  void tapAt(Offset p) {
    if (playButton.contains(p)) {
      playing = !playing;
      if (tagger.playhead >= config.length) tagger.seek(0);
      Sound.play(Sfx.click, volume: 0.5);
      return;
    }
    if (_onTimeline(p)) {
      _moveTo(_snap(p.dx));
      return;
    }
    for (var i = 0; i < config.tags.length; i++) {
      if (!tagButton(i).contains(p)) continue;
      switch (tagger.tag(config.tags[i].id)) {
        case TagResult.hit:
          Sound.play(Sfx.lock, volume: 0.6);
          _note = 'Tagged: ${config.tags[i].label}';
          _noteColor = pGood;
          if (tagger.solved) {
            playing = false;
            Sound.play(Sfx.success);
            solved.value = true;
          }
        case TagResult.already:
          _note = 'Already tagged.';
          _noteColor = const Color(0x99EDE4D3);
        case TagResult.miss:
          Sound.play(Sfx.error, volume: 0.35);
          _note = 'Not here. Listen again.';
          _noteColor = pEmber;
          _shake = i;
          _shakeUntil = time + 0.3;
      }
      return;
    }
  }

  @override
  void dragStart(Offset p) {
    if (_onTimeline(p)) _moveTo(_snap(p.dx));
  }

  @override
  void dragMove(Offset p) {
    if (_onTimeline(p) || p.dy < _tagsTop - 10) _moveTo(_snap(p.dx));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!playing || solved.value) return;
    _moveTo(tagger.playhead + dt);
    if (tagger.playhead >= config.length) playing = false;
  }

  /// The waveform, built once: a deterministic hash for the hiss, with a
  /// swell at every sound. [compareTo] is drawn faintly behind it.
  Picture _buildWave() {
    final rec = PictureRecorder();
    final c = Canvas(rec);
    c.drawRRect(RRect.fromRectAndRadius(panel, const Radius.circular(10)), Paint()..color = const Color(0xFF14181E));
    void bars(CallTaggerConfig cfg, Color color, double widthFactor, {double scale = 1}) {
      const n = 120;
      final step = panel.width / n;
      final paint = Paint()..color = color;
      for (var i = 0; i < n; i++) {
        final t = (i + 0.5) / n * config.length;
        if (t > cfg.length) break;
        var a = 0.12 + 0.18 * _hash(i * 7 + cfg.events.length);
        for (final e in cfg.events) {
          final d = (t - e.at) / 0.9;
          a += 0.75 * exp(-d * d);
        }
        final h = min(1.0, a * scale) * (panel.height / 2 - 8);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(panel.left + (i + 0.5) * step, panel.center.dy), width: step * widthFactor, height: h * 2), const Radius.circular(1.5)), paint);
      }
    }
    final other = config.compareTo;
    if (other != null) bars(other, const Color(0xBBC9A15B), 0.95, scale: 1.18);
    bars(config, const Color(0xFF6FA8C8), other != null ? 0.4 : 0.5, scale: other != null ? 0.85 : 1);
    return rec.endRecording();
  }

  static double _hash(int i) {
    final x = sin(i * 12.9898) * 43758.5453;
    return x - x.floorToDouble();
  }

  String _clock(double t) {
    final s = t.floor();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  void paint(Canvas canvas) {
    drawTextIn(canvas, _note, const Rect.fromLTWH(-200, -290, 400, 30), size: 14, color: _noteColor, weight: FontWeight.w800, maxLines: 1);
    if (config.compareTo != null) {
      drawTextIn(canvas, 'Gold: the aired call', const Rect.fromLTWH(-190, -258, 380, 22), size: 12, color: pBrass, maxLines: 1);
    }
    canvas.drawPicture(_wave ??= _buildWave());
    final px = _x(tagger.playhead);
    // What you've heard so far: a marker per sound, filled once tagged.
    for (final e in tagger.heard) {
      final i = config.events.indexOf(e);
      final x = _x(e.at);
      final done = tagger.tagged.contains(i);
      canvas.drawCircle(Offset(x, panel.top + 12), 5, Paint()..color = done ? pGood : pBone.withValues(alpha: 0.5));
      if (done) canvas.drawLine(Offset(x, panel.top + 18), Offset(x, panel.bottom - 6), Paint()..color = const Color(0x667BC47F)..strokeWidth = 2);
    }
    canvas.drawLine(Offset(px, panel.top), Offset(px, panel.bottom), Paint()..color = pEmber..strokeWidth = 2);
    // The scrub bar.
    canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(13)), Paint()..color = const Color(0xFF1C1E26));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(bar.left, bar.top, max(bar.left + 13, px), bar.bottom), const Radius.circular(13)), Paint()..color = const Color(0xFF3A2E1C));
    canvas.drawCircle(Offset(px, bar.center.dy), 11, Paint()..color = pBrass);
    drawButton(canvas, playButton, playing ? 'Pause' : 'Play', fill: const Color(0xFF2A3A48));
    // The latest sounds, in words.
    final heard = tagger.heard;
    final recent = heard.length <= 2 ? heard : heard.sublist(heard.length - 2);
    final words = recent.isEmpty ? '${_clock(tagger.playhead)} / ${_clock(config.length)}' : '${_clock(tagger.playhead)}  ${recent.map((e) => e.caption).join('  ·  ')}';
    drawTextIn(canvas, words, _captionArea, size: 13, align: TextAlign.left, maxLines: 2);
    for (var i = 0; i < config.tags.length; i++) {
      var r = tagButton(i);
      if (_shake == i && time < _shakeUntil) r = r.translate(sin(time * 60) * 4, 0);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)), Paint()..color = const Color(0xFF241A1D));
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)), Paint()..color = const Color(0x55C9A15B)..style = PaintingStyle.stroke..strokeWidth = 1.5);
      drawTextIn(canvas, config.tags[i].label, r.deflate(6), size: 13, weight: FontWeight.w700, maxLines: 2);
    }
  }
}
