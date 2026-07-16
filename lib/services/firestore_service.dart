import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_profile.dart';

/// All Firestore reads/writes live here. Collections used:
///   users/{uid}                      -> profile + preferences + gamification state
///   users/{uid}/messages/{messageId} -> chat history for that user
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  /// Creates the user doc on first login if it doesn't exist yet.
  /// Returns the resulting profile.
  Future<UserProfile> ensureUserDocument(User firebaseUser) async {
    final docRef = _userDoc(firebaseUser.uid);
    final snapshot = await docRef.get();

    if (snapshot.exists) {
      return UserProfile.fromMap(firebaseUser.uid, snapshot.data()!);
    }

    final newProfile = UserProfile(
      uid: firebaseUser.uid,
      displayName: firebaseUser.displayName ?? 'New User',
      email: firebaseUser.email ?? '',
      photoUrl: firebaseUser.photoURL ?? '',
      interests: const [],
      points: 0,
      currentStreak: 0,
      longestStreak: 0,
      lastActiveDate: null,
      badges: const [],
      onboardingComplete: false,
      createdAt: DateTime.now(),
    );

    await docRef.set(newProfile.toMap());
    return newProfile;
  }

  Stream<UserProfile> watchProfile(String uid) {
    return _userDoc(uid).snapshots().map(
          (snap) => UserProfile.fromMap(uid, snap.data() ?? {}),
    );
  }

  Future<UserProfile> getProfile(String uid) async {
    final snap = await _userDoc(uid).get();
    return UserProfile.fromMap(uid, snap.data() ?? {});
  }

  /// Step 2: save the interests picked during onboarding.
  Future<void> saveInterests(String uid, List<String> interests) async {
    await _userDoc(uid).update({
      'interests': interests,
      'onboardingComplete': true,
    });
  }

  /// Persists any partial update to the user doc (used by GamificationService).
  Future<void> updateFields(String uid, Map<String, dynamic> fields) async {
    await _userDoc(uid).update(fields);
  }

  // ---------- Chat history ----------

  CollectionReference<Map<String, dynamic>> _messages(String uid) =>
      _userDoc(uid).collection('messages');

  Future<void> saveMessage(
      String uid, {
        required String role, // 'user' or 'assistant'
        required String content,
      }) async {
    await _messages(uid).add({
      'role': role,
      'content': content,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> watchMessages(String uid) {
    return _messages(uid)
        .orderBy('timestamp')
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.data()).toList());
  }

  // ---------- Leaderboard ----------

  /// Top N users by points, for the optional leaderboard screen.
  Future<List<UserProfile>> topUsers({int limit = 20}) async {
    final snap = await _db
        .collection('users')
        .orderBy('points', descending: true)
        .limit(limit)
        .get();

    return snap.docs.map((d) => UserProfile.fromMap(d.id, d.data())).toList();
  }
}
