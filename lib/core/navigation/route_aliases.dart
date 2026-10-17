import 'package:flutter/widgets.dart';

/// Maintains legacy web navigation aliases without changing screen routing.
const reactPathAliases = <String, String>{
  '/': '/dashboard',
  '/gamification/leaderboard': '/league',
  '/gamification/quests': '/quests',
  '/gamification/shop': '/gem-store',
  '/learn/vocabulary': '/vocabulary',
  '/learn/stories': '/stories',
  '/learn/achievements': '/achievements',
  '/practice/match': '/match-madness',
  '/practice/radio': '/radio',
  '/practice/speaking': '/speaking',
  '/practice/quests': '/side-quests',
  '/welcome': '/onboarding',
  '/change-language': '/settings/language',
};

RouteSettings canonicalizeRouteSettings(RouteSettings settings) {
  final alias = reactPathAliases[settings.name];
  if (alias == null) return settings;
  return RouteSettings(name: alias, arguments: settings.arguments);
}
