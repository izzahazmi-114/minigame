import '../../scene/room_art.dart';
import 'art/bedroom.dart';
import 'art/dining.dart';
import 'art/drawing_room.dart';
import 'art/foyer.dart';
import 'art/fuse_room.dart';
import 'art/garden.dart';
import 'art/guest_wing.dart';
import 'art/kitchen.dart';
import 'art/study.dart';

/// Drawings for Villa Kemboja's rooms, one file per room under art/. Each
/// room also registers a glow: moonlight through its windows, candles,
/// embers or the fuse board's LED, drawn above the darkness.
void registerFrangipaniArt() {
  registerRoomArt('foyer', paintFoyer);
  registerRoomGlow('foyer', glowFoyer);
  registerRoomArt('dining', paintDining);
  registerRoomGlow('dining', glowDining);
  registerRoomArt('fuse_room', paintFuseRoom);
  registerRoomGlow('fuse_room', glowFuseRoom);
  registerRoomArt('bedroom', paintBedroom);
  registerRoomGlow('bedroom', glowBedroom);
  registerRoomArt('kitchen', paintKitchen);
  registerRoomGlow('kitchen', glowKitchen);
  registerRoomArt('study', paintStudy);
  registerRoomGlow('study', glowStudy);
  registerRoomArt('drawing_room', paintDrawingRoom);
  registerRoomGlow('drawing_room', glowDrawingRoom);
  registerRoomArt('garden', paintGarden);
  registerRoomGlow('garden', glowGarden);
  registerRoomArt('guest_wing', paintGuestWing);
  registerRoomGlow('guest_wing', glowGuestWing);
}
