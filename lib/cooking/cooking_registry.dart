import 'engine/cook_data.dart';
import 'nenek/nenek_story.dart';

/// Every cooking story, in the order the Cooking tab shows them.
final List<CookStory Function()> allCookStories = [buildNenekStory];
