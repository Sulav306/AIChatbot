import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/gamification_service.dart';
import '../services/ai_service.dart';
import '../models/user_profile.dart';
import '../widgets/chat_bubble.dart';
import 'leaderboard_screen.dart';
import 'profile_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _sending = false;

  Future<void> _sendMessage(UserProfile profile) async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    final firestore = context.read<FirestoreService>();
    final gamification = context.read<GamificationService>();

    setState(() => _sending = true);
    _controller.clear();

    await firestore.saveMessage(profile.uid, role: 'user', content: text);

    try {
      // Requirement #3: preferences drive the system prompt for every reply.
      final history = await firestore.watchMessages(profile.uid).first;
      final formattedHistory = history
          .map((m) => {
        'role': m['role'] as String,
        'content': m['content'] as String,
      })
          .toList();

      final aiReply = await AiService.reply(
        interests: profile.interests,
        history: formattedHistory,
      );

      await firestore.saveMessage(profile.uid,
          role: 'assistant', content: aiReply);

      // Requirement #4: points/streak/badges/level on each meaningful turn.
      final result = await gamification.registerChatInteraction(profile);
      if (mounted) _showGamificationFeedback(result);
    } catch (e) {
      await firestore.saveMessage(profile.uid,
          role: 'assistant',
          content:
          "Sorry, I couldn't reach the AI service just now. ($e)");
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToBottom();
    }
  }

  void _showGamificationFeedback(GamificationResult result) {
    final messages = <String>['+${result.pointsAwarded} pts'];
    if (result.leveledUp) messages.add('Leveled up to ${result.newLevel}! 🎉');
    for (final badge in result.newBadges) {
      messages.add('Badge unlocked: ${badge.emoji} ${badge.title}');
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(messages.join('  ·  ')),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final uid = authService.currentUser!.uid;

    return StreamBuilder<UserProfile>(
      stream: firestoreService.watchProfile(uid),
      builder: (context, profileSnapshot) {
        if (!profileSnapshot.hasData) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final profile = profileSnapshot.data!;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Text('AI Companion'),
                const SizedBox(width: 10),
                _StatChip(icon: Icons.star, label: '${profile.points}'),
                const SizedBox(width: 6),
                _StatChip(
                    icon: Icons.local_fire_department,
                    label: '${profile.currentStreak}d'),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.leaderboard),
                tooltip: 'Leaderboard',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.person),
                tooltip: 'Profile',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => ProfileScreen(profile: profile)),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: firestoreService.watchMessages(uid),
                  builder: (context, messagesSnapshot) {
                    final messages = messagesSnapshot.data ?? [];
                    if (messages.isEmpty) {
                      return Center(
                        child: Text(
                          'Ask me anything — I\'ll tailor it to '
                              '${profile.interests.join(", ")}.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.black45),
                        ),
                      );
                    }

                    _scrollToBottom();
                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final m = messages[index];
                        return ChatBubble(
                          text: m['content'] as String,
                          isUser: m['role'] == 'user',
                        );
                      },
                    );
                  },
                ),
              ),
              if (_sending)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onSubmitted: (_) => _sendMessage(profile),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed:
                        _sending ? null : () => _sendMessage(profile),
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
