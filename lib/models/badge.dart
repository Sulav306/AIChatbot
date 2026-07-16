/// Static catalogue of badges. A user "has" a badge if its id is present
/// in UserProfile.badges. Kept as plain data so new badges can be added
/// without touching gamification logic beyond the unlock-condition checks.
class AppBadge {
  final String id;
  final String title;
  final String description;
  final String emoji;

  const AppBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
  });

  static const List<AppBadge> catalogue = [
    AppBadge(
      id: 'first_question',
      title: 'First Steps',
      description: 'Asked your first question',
      emoji: '🌱',
    ),
    AppBadge(
      id: 'five_questions',
      title: '5 Questions Asked',
      description: 'Asked 5 questions total',
      emoji: '🗨️',
    ),
    AppBadge(
      id: 'fifty_questions',
      title: 'Curious Mind',
      description: 'Asked 50 questions total',
      emoji: '🧠',
    ),
    AppBadge(
      id: 'three_day_streak',
      title: '3-Day Streak',
      description: 'Chatted 3 days in a row',
      emoji: '🔥',
    ),
    AppBadge(
      id: 'seven_day_streak',
      title: '7-Day Streak',
      description: 'Chatted 7 days in a row',
      emoji: '🔥🔥',
    ),
    AppBadge(
      id: 'thirty_day_streak',
      title: '30-Day Streak',
      description: 'Chatted 30 days in a row',
      emoji: '🏆',
    ),
    AppBadge(
      id: 'level_explorer',
      title: 'Explorer Reached',
      description: 'Reached the Explorer level',
      emoji: '🧭',
    ),
    AppBadge(
      id: 'level_pro',
      title: 'Pro Reached',
      description: 'Reached the Pro level',
      emoji: '⭐',
    ),
  ];

  static AppBadge byId(String id) =>
      catalogue.firstWhere((b) => b.id == id, orElse: () => catalogue.first);
}

/// Gamification tuning constants — change these in one place.
class GamificationConfig {
  static const int pointsPerMessage = 10;
  static const int explorerThreshold = 150;
  static const int proThreshold = 500;
}
