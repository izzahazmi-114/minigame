import '../../scene/room_art.dart';
import 'art/a_corridor.dart';
import 'art/cabin_3.dart';
import 'art/cabin_6.dart';
import 'art/cabin_7.dart';
import 'art/carriage_b.dart';
import 'art/dining_car.dart';
import 'art/luggage_van.dart';
import 'art/pantry.dart';
import 'art/platform.dart';
import 'art/staff_compartment.dart';

/// Drawings for the Bintang Timur, one file per room under art/. Cabins 6
/// and 7 share their art with their close-search rooms. The torch rooms
/// also register a glow drawn above the darkness: the moon through a
/// window, compartment lamps, night lights and the radio's LED. The dining
/// car, pantry and platform are lit lens rooms, so they have none.
/// Registering is idempotent, so building the case again is harmless.
void registerNightTrainArt() {
  registerRoomArt('nt_a_corridor', paintCorridor);
  registerRoomGlow('nt_a_corridor', glowCorridor);
  registerRoomArt('nt_cabin_3', paintCabin3);
  registerRoomGlow('nt_cabin_3', glowCabin3);
  registerRoomArt('nt_cabin_6', paintCabin6);
  registerRoomGlow('nt_cabin_6', glowCabin6);
  registerRoomArt('nt_cabin_7', paintCabin7);
  registerRoomGlow('nt_cabin_7', glowCabin7);
  registerRoomArt('nt_carriage_b', paintCarriageB);
  registerRoomGlow('nt_carriage_b', glowCarriageB);
  registerRoomArt('nt_staff_compartment', paintStaff);
  registerRoomGlow('nt_staff_compartment', glowStaff);
  registerRoomArt('nt_luggage_van', paintLuggageVan);
  registerRoomGlow('nt_luggage_van', glowLuggageVan);
  registerRoomArt('nt_dining_car', paintDiningCar);
  registerRoomArt('nt_pantry', paintPantry);
  registerRoomArt('nt_platform_padang_besar', paintPlatform);
}
