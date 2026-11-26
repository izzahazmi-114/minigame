import 'cases/dead_air/dead_air_case.dart';
import 'cases/frangipani/frangipani_case.dart';
import 'cases/night_train/night_train_case.dart';
import 'cases/penthouse/penthouse_case.dart';
import 'cases/unit_901/unit_901_case.dart';
import 'engine/case_data.dart';

/// Every mystery case in the app, in the order shown.
final List<StoryCase Function()> allCases = [buildFrangipaniCase, buildPenthouseCase, buildNightTrainCase, buildUnit901Case, buildDeadAirCase];
