/// Game constants — one place to tune the app.
class GameConstants {
  // maxHearts is served live by the API (game_settings). Do NOT hardcode.
  static const int xpPerLevel = 100;
  static const int streakFreezeCost = 50;
  static const int heartRefillCost = 30;
  static const int hintPackCost = 20;

  /// Duolingo path offset cycle (in "indent units" of 40px)
  static const List<int> pathOffsetCycle = [0, 1, 2, 1, 0, -1, -2, -1];
  static const double pathIndentPx = 40;
}

class RouteNames {
  static const login = '/login';
  static const register = '/register';
  static const dashboard = '/';
  static const learn = '/learn';
  static const coursesPicker = '/courses-picker';
  static const onboarding = '/onboarding';
  static const exercise = '/exercise';
  static const result = '/result';
  static const progress = '/progress';
  static const achievements = '/achievements';
  static const leaderboard = '/leaderboard';
  static const stories = '/stories';
  static const story = '/story';
  static const vocabulary = '/vocabulary';
  static const marketplace = '/marketplace';
  static const widgetDetail = '/widget-detail';
  static const profile = '/profile';
}
