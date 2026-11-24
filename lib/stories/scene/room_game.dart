import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';

import '../engine/case_data.dart';
import 'room_art.dart';

/// A dark room explored by torchlight. Drag to move the torch; tap
/// something under the beam to inspect it.
class RoomGame extends FlameGame with DragCallbacks, TapCallbacks {
  RoomGame(this.room, {required this.onInspect, required this.onExit, this.searchTargets, Set<String>? inspected, this.interactive = true})
    : inspected = inspected ?? {};

  static final Vector2 viewSize = Vector2(420, 760);
  static const double beamRadius = 110;

  /// The magnifying glass in lens rooms, and how much it zooms.
  static const double lensRadius = 70;
  static const double lensZoom = 1.8;

  /// How close to the torch centre a tap must be to count.
  static const double reach = 90;

  final Room room;
  final void Function(Hotspot) onInspect;
  final void Function(RoomExit) onExit;

  /// In search mode (a crime-scene puzzle), the hotspot ids to find.
  final Set<String>? searchTargets;

  /// Hotspots already looked at: they get a faint marker.
  final Set<String> inspected;

  /// False for a backdrop behind dialogue.
  final bool interactive;

  Offset torch = const Offset(0, 40);
  double time = 0;

  @override
  Color backgroundColor() => const Color(0xFF000000);

  @override
  Future<void> onLoad() async {
    camera.viewfinder
      ..anchor = Anchor.center
      ..visibleGameSize = viewSize;
    world.add(_RoomView());
  }

  Rect get _bounds => Rect.fromCenter(center: Offset.zero, width: viewSize.x, height: viewSize.y);

  void moveTorch(Offset delta) {
    final b = _bounds;
    final next = torch + delta;
    torch = Offset(next.dx.clamp(b.left, b.right), next.dy.clamp(b.top, b.bottom));
  }

  /// A tap at [p] in world units.
  void tapAt(Offset tap) {
    if (!interactive) return;
    final p = lensToRoom(room, torch, tap);
    if ((p - torch).distance > reach) {
      moveTorch(p - torch);
      return;
    }
    for (final h in room.hotspots) {
      if (h.area.inflate(8).contains(p)) {
        inspected.add(h.id);
        onInspect(h);
        return;
      }
    }
    for (final x in room.exits) {
      if (x.area.inflate(8).contains(p)) {
        onExit(x);
        return;
      }
    }
    moveTorch(p - torch);
  }

  Offset _local(Vector2 canvas) => camera.globalToLocal(canvas).toOffset();

  @override
  void onTapUp(TapUpEvent event) => tapAt(_local(event.canvasPosition));

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (!interactive) return;
    final to = _local(event.canvasEndPosition);
    final from = _local(event.canvasStartPosition);
    moveTorch(to - from);
  }

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;
    if (!interactive) {
      // A slow drift so backdrops feel alive.
      torch = Offset(sin(time * 0.4) * 90, -40 + cos(time * 0.3) * 60);
    }
  }
}

/// In a lens room, the glass shows everything bigger around its centre, so
/// a tap on what you see inside it means the real spot under it. Taps
/// outside the glass (and in torch rooms) are left as they are.
Offset lensToRoom(Room room, Offset lens, Offset tap) {
  if (room.searchTool != SearchTool.lens || (tap - lens).distance > RoomGame.lensRadius) return tap;
  return lens + (tap - lens) / RoomGame.lensZoom;
}

/// Where a point of the room appears through the lens (the reverse).
Offset roomToLens(Offset lens, Offset point) => lens + (point - lens) * RoomGame.lensZoom;

class _RoomView extends Component with HasGameReference<RoomGame> {
  @override
  void render(Canvas canvas) {
    final g = game;
    paintRoomScene(canvas, g.room, g.camera.visibleWorldRect, torch: g.torch, time: g.time, inspected: g.inspected, targets: g.searchTargets);
  }
}

/// Draws [room] in the dark with a torch beam at [torch]: the scenery, door
/// labels, the darkness, glints on things to look at and markers on things
/// already seen. Shared by rooms and the crime-scene search.
void paintRoomScene(
  Canvas canvas,
  Room room,
  Rect view, {
  required Offset torch,
  required double time,
  required Set<String> inspected,
  Set<String>? targets,
  bool showExits = true,
}) {
  final art = roomArt(room.art);
  art(canvas, view, time);
  if (showExits) {
    for (final x in room.exits) {
      _label(canvas, '› ${x.label}', x.area.center, const Color(0x99EDE4D3));
    }
  }

  final lens = room.searchTool == SearchTool.lens;
  final double r;
  if (lens) {
    // A magnifying glass: the room redrawn bigger inside a brass ring.
    r = RoomGame.lensRadius;
    final glass = Rect.fromCircle(center: torch, radius: r);
    canvas.drawCircle(torch.translate(3, 5), r + 6, Paint()..color = const Color(0x55000000));
    canvas.save();
    canvas.clipPath(Path()..addOval(glass));
    canvas.translate(torch.dx, torch.dy);
    canvas.scale(RoomGame.lensZoom);
    canvas.translate(-torch.dx, -torch.dy);
    art(canvas, view, time);
    canvas.restore();
    canvas.drawCircle(torch, r, Paint()..shader = Gradient.radial(torch.translate(-r * 0.4, -r * 0.4), r, const [Color(0x33FFFFFF), Color(0x00FFFFFF)]));
    canvas.drawCircle(torch, r, Paint()
      ..color = const Color(0xFFC9A15B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7);
    final handle = Offset(torch.dx + r * 0.72, torch.dy + r * 0.72);
    canvas.drawLine(handle, handle.translate(r * 0.55, r * 0.55), Paint()
      ..color = const Color(0xFF5A3A22)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round);
  } else {
    // Darkness with a torch-shaped hole. It flickers in the darkest rooms.
    final flicker = room.darkness > 0.8 ? 0.93 + 0.07 * sin(time * 23) * sin(time * 7.3) : 1.0;
    r = RoomGame.beamRadius * flicker;
    canvas.saveLayer(view, Paint());
    canvas.drawRect(view, Paint()..color = Color.fromRGBO(0, 0, 0, room.darkness));
    canvas.drawCircle(
      torch,
      r * 1.25,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = Gradient.radial(torch, r * 1.25, const [Color(0xFF000000), Color(0xCC000000), Color(0x00000000)], const [0.0, 0.6, 1.0]),
    );
    canvas.restore();
    canvas.drawCircle(torch, r, Paint()..shader = Gradient.radial(torch, r, const [Color(0x22FFE0A0), Color(0x00FFE0A0)]));
  }

  for (final h in room.hotspots) {
    var c = h.area.center;
    var near = (c - torch).distance < r;
    if (lens) {
      // Mark things where they appear through the glass.
      c = roomToLens(torch, c);
      near = (c - torch).distance < r - 6;
      if (!near) continue;
    }
    if (inspected.contains(h.id)) {
      canvas.drawCircle(c, 4, Paint()..color = const Color(0x88E05A47));
    } else if (near) {
      final a = 0.35 + 0.35 * sin(time * 5 + c.dx);
      canvas.drawCircle(c, 6, Paint()..color = Color.fromRGBO(255, 240, 200, a));
    }
  }
  if (targets != null) {
    final found = targets.where(inspected.contains).length;
    _label(canvas, 'Found $found of ${targets.length}', Offset(0, view.top + 60), const Color(0xFFEDE4D3));
  }
}

void _label(Canvas canvas, String text, Offset at, Color color) {
  final pb = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: 14, fontWeight: FontWeight.w700))
    ..pushStyle(TextStyle(color: color))
    ..addText(text);
  final p = pb.build()..layout(const ParagraphConstraints(width: 200));
  canvas.drawParagraph(p, at - Offset(100, p.height / 2));
}
