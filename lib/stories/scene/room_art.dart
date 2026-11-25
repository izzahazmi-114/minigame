import 'dart:ui';

/// Draws one room's scenery (before the darkness goes on top). [view] is
/// the visible world rect, centred on (0, 0); [time] is seconds since the
/// room opened, for flickers and rain.
typedef RoomPainter = void Function(Canvas canvas, Rect view, double time);

final Map<String, RoomPainter> _painters = {};

void registerRoomArt(String id, RoomPainter painter) => _painters[id] = painter;

/// Light sources drawn on top of the darkness (lamps, a glowing screen), so
/// they stay lit outside the torch beam.
final Map<String, RoomPainter> _glows = {};

void registerRoomGlow(String id, RoomPainter painter) => _glows[id] = painter;

RoomPainter? roomGlow(String id) => _glows[id];

RoomPainter roomArt(String id) => _painters[id] ?? plainRoom;

/// A bare dark room: walls, floorboards and a skirting line.
void plainRoom(Canvas canvas, Rect view, double time) {
  canvas.drawRect(view, Paint()..color = const Color(0xFF2B2224));
  final floor = Rect.fromLTRB(view.left, 120, view.right, view.bottom);
  canvas.drawRect(floor, Paint()..color = const Color(0xFF3A2A22));
  final board = Paint()
    ..color = const Color(0x33000000)
    ..strokeWidth = 2;
  for (var x = view.left; x < view.right; x += 46) {
    canvas.drawLine(Offset(x, 120), Offset(x - 60, view.bottom), board);
  }
  canvas.drawRect(Rect.fromLTRB(view.left, 110, view.right, 122), Paint()..color = const Color(0xFF1C1414));
}
