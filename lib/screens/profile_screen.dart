import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_profile.dart';
import '../models/badge.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';

class ProfileScreen extends StatelessWidget {
  final UserProfile profile;
  const ProfileScreen({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final earnedBadges =
    profile.badges.map((id) => AppBadge.byId(id)).toList();
    final unearnedBadges = AppBadge.catalogue
        .where((b) => !profile.badges.contains(b.id))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () => context.read<AuthService>().signOut(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.primary.withOpacity(0.15),
            backgroundImage:
            profile.photoUrl.isNotEmpty ? NetworkImage(profile.photoUrl) : null,
            child: profile.photoUrl.isEmpty
                ? Text(
              profile.displayName.isNotEmpty
                  ? profile.displayName[0].toUpperCase()
                  : '?',
              style: const TextStyle(fontSize: 28),
            )
                : null,
          ),
          const SizedBox(height: 12),
          Text(profile.displayName,
              style:
              const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(profile.email, style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 20),

          _LevelCard(profile: profile),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                  child: _StatBox(
                      label: 'Points', value: '${profile.points}')),
              const SizedBox(width: 12),
              Expanded(
                  child: _StatBox(
                      label: 'Current Streak',
                      value: '${profile.currentStreak}🔥')),
              const SizedBox(width: 12),
              Expanded(
                  child: _StatBox(
                      label: 'Best Streak',
                      value: '${profile.longestStreak}')),
            ],
          ),
          const SizedBox(height: 24),

          Text('Interests',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: profile.interests
                .map((i) => Chip(label: Text(i)))
                .toList(),
          ),
          const SizedBox(height: 24),

          Text('Badges (${earnedBadges.length}/${AppBadge.catalogue.length})',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 3.2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            children: [
              ...earnedBadges.map((b) => _BadgeTile(badge: b, earned: true)),
              ...unearnedBadges.map((b) => _BadgeTile(badge: b, earned: false)),
            ],
          ),
        ],
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  final UserProfile profile;
  const _LevelCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    final toNext = profile.pointsToNextLevel;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.military_tech, color: Colors.white, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Level: ${profile.level}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                Text(
                  toNext != null
                      ? '$toNext points to next level'
                      : 'Max level reached!',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)
        ],
      ),
      child: Column(
        children: [
          Text(value,
              style:
              const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final AppBadge badge;
  final bool earned;
  const _BadgeTile({required this.badge, required this.earned});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: earned ? 1.0 : 0.35,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.black12),
        ),
        child: Row(
          children: [
            Text(badge.emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(badge.title,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis),
                  Text(badge.description,
                      style: const TextStyle(fontSize: 10),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
