import '../../scene/room_art.dart';
import 'art/balcony.dart';
import 'art/basement.dart';
import 'art/gate.dart';
import 'art/incident.dart';
import 'art/lift_lobby.dart';
import 'art/living.dart';
import 'art/security.dart';
import 'art/study.dart';

/// Drawings for Menara Seri: a glass penthouse above Kuala Lumpur at night,
/// the building's back rooms, the police incident room and KLIA, one file
/// per room under art/. These are lens rooms with no darkness, so they
/// register no glows: the lamps, screens and city light live in the art.
void registerPenthouseArt() {
  registerRoomArt('pf_living', paintLiving);
  registerRoomArt('pf_balcony', paintBalcony);
  registerRoomArt('pf_study', paintStudy);
  registerRoomArt('pf_lift', paintLiftLobby);
  registerRoomArt('pf_security', paintSecurity);
  registerRoomArt('pf_basement', paintBasement);
  registerRoomArt('pf_incident', paintIncident);
  registerRoomArt('pf_gate', paintGate);
}
