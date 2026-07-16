import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/gamification_service.dart';
import 'models/user_profile.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/chat_screen.dart';
import 'utils/constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const AiChatApp());
}

class AiChatApp extends StatelessWidget {
  const AiChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<FirestoreService>(create: (_) => FirestoreService()),
        ProxyProvider<FirestoreService, GamificationService>(
          update: (_, firestore, __) => GamificationService(firestore),
        ),
      ],
      child: MaterialApp(
        title: 'AI Chat Companion',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const AuthGate(),
      ),
    );
  }
}

/// Routes the user to the right screen based on auth + onboarding state:
///   not signed in       -> LoginScreen
///   signed in, no prefs -> OnboardingScreen   (requirement #1: signup gate)
///   signed in, has prefs-> ChatScreen
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final firestoreService = context.read<FirestoreService>();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _SplashLoader();
        }

        final user = authSnapshot.data;
        if (user == null) {
          return const LoginScreen();
        }

        // User is authenticated — first make sure their Firestore profile
        // document exists (one-time creation on first login).
        return FutureBuilder<UserProfile>(
          future: firestoreService.ensureUserDocument(user),
          builder: (context, creationSnapshot) {
            if (!creationSnapshot.hasData) {
              return const _SplashLoader();
            }

            // Then WATCH the profile as a stream, so the moment the
            // onboarding screen saves interests, this rebuilds and routes
            // to ChatScreen automatically — no manual navigation needed.
            return StreamBuilder<UserProfile>(
              stream: firestoreService.watchProfile(user.uid),
              initialData: creationSnapshot.data,
              builder: (context, profileSnapshot) {
                if (!profileSnapshot.hasData) {
                  return const _SplashLoader();
                }

                final profile = profileSnapshot.data!;
                if (!profile.onboardingComplete) {
                  return const OnboardingScreen();
                }

                return const ChatScreen();
              },
            );
          },
        );
      },
    );
  }
}

class _SplashLoader extends StatelessWidget {
  const _SplashLoader();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
