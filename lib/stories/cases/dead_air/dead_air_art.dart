import '../../scene/room_art.dart';
import 'art/booth.dart';
import 'art/liza.dart';
import 'art/roof.dart';
import 'art/station.dart';
import 'art/studio.dart';

/// Drawings for Gelombang 89.1 FM and Kak Liza's flat, grouped by place
/// under art/ (the studio and its on-air backdrop share one file). Only the
/// two torch rooms, the roof and the transmitter hut, register a glow drawn
/// above the darkness. Registering is idempotent.
void registerDeadAirArt() {
  registerRoomArt('da_studio', paintStudio);
  registerRoomArt('da_studio_on_air', paintStudioOnAir);
  registerRoomArt('da_booth', paintBooth);
  registerRoomArt('da_logger_room', paintLoggerRoom);
  registerRoomArt('da_station_office', paintStationOffice);
  registerRoomArt('da_station_corridor', paintStationCorridor);
  registerRoomArt('da_guard_desk', paintGuardDesk);
  registerRoomArt('da_liza_flat', paintLizaFlat);
  registerRoomArt('da_liza_balcony', paintLizaBalcony);
  registerRoomArt('da_roof', paintRoof);
  registerRoomGlow('da_roof', glowRoof);
  registerRoomArt('da_transmitter_hut', paintTransmitterHut);
  registerRoomGlow('da_transmitter_hut', glowTransmitterHut);
}
