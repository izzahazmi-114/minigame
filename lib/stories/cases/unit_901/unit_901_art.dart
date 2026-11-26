import '../../scene/room_art.dart';
import 'art/anis_flat.dart';
import 'art/backdrops.dart';
import 'art/basement.dart';
import 'art/bin_room.dart';
import 'art/corridor.dart';
import 'art/guardhouse.dart';
import 'art/laundry.dart';
import 'art/mira_balcony.dart';
import 'art/mira_flat.dart';
import 'art/office.dart';
import 'art/unit_902.dart';
import 'art/zafran_car.dart';

/// Drawings for Residensi Kenanga, one file per room under art/ (the two
/// backdrop-only rooms share one). The torch rooms (9-02 with its power
/// off, car park B2, the bin room and Zafran's car) also register a glow
/// drawn above the darkness: car-park light through blinds and windscreen,
/// a bare bulb, the laptop's screen and the dashcam's red light. The lit
/// rooms have none. Registering is idempotent, so building the case again
/// is harmless.
void registerUnit901Art() {
  registerRoomArt('u9_office', paintOffice);
  registerRoomArt('u9_anis_flat', paintAnisFlat);
  registerRoomArt('u9_corridor_9', paintCorridor);
  registerRoomArt('u9_laundry', paintLaundry);
  registerRoomArt('u9_unit_902', paintUnit902);
  registerRoomGlow('u9_unit_902', glowUnit902);
  registerRoomArt('u9_basement_b2', paintBasement);
  registerRoomGlow('u9_basement_b2', glowBasement);
  registerRoomArt('u9_guardhouse', paintGuardhouse);
  registerRoomArt('u9_mira_flat', paintMiraFlat);
  registerRoomArt('u9_mira_balcony', paintMiraBalcony);
  registerRoomArt('u9_bin_room', paintBinRoom);
  registerRoomGlow('u9_bin_room', glowBinRoom);
  registerRoomArt('u9_zafran_car', paintZafranCar);
  registerRoomGlow('u9_zafran_car', glowZafranCar);
  registerRoomArt('u9_restaurant', paintRestaurant);
  registerRoomArt('u9_meeting_room', paintMeetingRoom);
}
