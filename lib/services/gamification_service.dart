import '../models/badge.dart';
import '../models/user_profile.dart';
import 'firestore_service.dart';

/// Result of processing one chat interaction, so the UI can show
/// "+10 points", a streak toast, or a badge-unlock animation.
class GamificationResult {
  final int pointsAwarded;
  final bool streakExtended;
  final List<AppBadge> newBadges;
  final bool leveledUp;
  final String newLevel;

  GamificationResult({
    required this.pointsAwarded,
    required this.streakExtended,
    required this.newBadges,
    required this.leveledUp,
    required this.newLevel,
  });
}

/// Encapsulates every gamification rule so screens just call
/// `registerChatInteraction()` after each meaningful message.
class GamificationService {
  final FirestoreService _firestore;
  GamificationService(this._firestore);

  Future<GamificationResult> registerChatInteraction(
      UserProfile profile) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // ---- Streak logic ----
    int newStreak = profile.currentStreak;
    bool streakExtended = false;

    final last = profile.lastActiveDate;
    if (last == null) {
      newStreak = 1;
      streakExtended = true;
    } else {
      final lastDay = DateTime(last.year, last.month, last.day);
      final dayDiff = today.difference(lastDay).inDays;

      if (dayDiff == 0) {
        // Already active today — streak unchanged.
        newStreak = profile.currentStreak;
      } else if (dayDiff == 1) {
        newStreak = profile.currentStreak + 1;
        streakExtended = true;
      } else {
        newStreak = 1; // streak broken, restart
        streakExtended = true;
      }
    }

    final newLongest =
    newStreak > profile.longestStreak ? newStreak : profile.longestStreak;

    // ---- Points & question count (question count derived from points) ----
    final pointsAwarded = GamificationConfig.pointsPerMessage;
    final newPoints = profile.points + pointsAwarded;
    final questionsAsked = newPoints ~/ GamificationConfig.pointsPerMessage;

    // ---- Level ----
    final oldLevel = profile.level;
    final tempProfileLevel = _levelForPoints(newPoints);
    final leveledUp = tempProfileLevel != oldLevel;

    // ---- Badges ----
    final unlockedIds = Set<String>.from(profile.badges);
    final newlyUnlocked = <AppBadge>[];

    void tryUnlock(String id, bool condition) {
      if (condition && !unlockedIds.contains(id)) {
        unlockedIds.add(id);
        newlyUnlocked.add(AppBadge.byId(id));
      }
    }

    tryUnlock('first_question', questionsAsked >= 1);
    tryUnlock('five_questions', questionsAsked >= 5);
    tryUnlock('fifty_questions', questionsAsked >= 50);
    tryUnlock('three_day_streak', newStreak >= 3);
    tryUnlock('seven_day_streak', newStreak >= 7);
    tryUnlock('thirty_day_streak', newStreak >= 30);
    tryUnlock('level_explorer',
        tempProfileLevel == 'Explorer' || tempProfileLevel == 'Pro');
    tryUnlock('level_pro', tempProfileLevel == 'Pro');

    await _firestore.updateFields(profile.uid, {
      'points': newPoints,
      'currentStreak': newStreak,
      'longestStreak': newLongest,
      'lastActiveDate': now,
      'badges': unlockedIds.toList(),
    });

    return GamificationResult(
      pointsAwarded: pointsAwarded,
      streakExtended: streakExtended,
      newBadges: newlyUnlocked,
      leveledUp: leveledUp,
      newLevel: tempProfileLevel,
    );
  }

  String _levelForPoints(int points) {
    if (points >= GamificationConfig.proThreshold) return 'Pro';
    if (points >= GamificationConfig.explorerThreshold) return 'Explorer';
    return 'Beginner';
  }
}
