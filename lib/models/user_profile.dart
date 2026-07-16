import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents the `users/{uid}` document in Firestore.
class UserProfile {
  final String uid;
  final String displayName;
  final String email;
  final String photoUrl;
  final List<String> interests;
  final int points;
  final int currentStreak;
  final int longestStreak;
  final DateTime? lastActiveDate;
  final List<String> badges;
  final bool onboardingComplete;
  final DateTime createdAt;

  UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.photoUrl,
    required this.interests,
    required this.points,
    required this.currentStreak,
    required this.longestStreak,
    required this.lastActiveDate,
    required this.badges,
    required this.onboardingComplete,
    required this.createdAt,
  });

  /// Level is purely derived from points, so it can never drift out of sync.
  String get level {
    if (points >= 500) return 'Pro';
    if (points >= 150) return 'Explorer';
    return 'Beginner';
  }

  /// Points needed to reach the next level, or null if already at max.
  int? get pointsToNextLevel {
    if (points < 150) return 150 - points;
    if (points < 500) return 500 - points;
    return null;
  }

  factory UserProfile.fromMap(String uid, Map<String, dynamic> map) {
    return UserProfile(
      uid: uid,
      displayName: map['displayName'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
      interests: List<String>.from(map['interests'] ?? []),
      points: map['points'] ?? 0,
      currentStreak: map['currentStreak'] ?? 0,
      longestStreak: map['longestStreak'] ?? 0,
      lastActiveDate: (map['lastActiveDate'] as Timestamp?)?.toDate(),
      badges: List<String>.from(map['badges'] ?? []),
      onboardingComplete: map['onboardingComplete'] ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'email': email,
      'photoUrl': photoUrl,
      'interests': interests,
      'points': points,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'lastActiveDate':
      lastActiveDate != null ? Timestamp.fromDate(lastActiveDate!) : null,
      'badges': badges,
      'onboardingComplete': onboardingComplete,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
