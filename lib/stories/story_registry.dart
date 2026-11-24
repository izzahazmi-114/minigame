import 'cases/frangipani/frangipani_case.dart';
import 'cases/penthouse/penthouse_case.dart';
import 'engine/case_data.dart';

/// Every mystery case in the app, in the order shown.
final List<StoryCase Function()> allCases = [buildFrangipaniCase, buildPenthouseCase];
