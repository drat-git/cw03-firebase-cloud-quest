import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'screens/challenge_screen.dart';
import 'screens/sign_in_screen.dart';
import 'services/auth_service.dart';
import 'services/challenge_service.dart';

class CloudQuestApp extends StatelessWidget {
  const CloudQuestApp(this.auth, this.quests, {super.key});
  final AuthService auth;
  final ChallengeService quests;

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xff284da7);
    return MaterialApp(
      title: 'Cloud Quest',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
        scaffoldBackgroundColor: const Color(0xfff4f6fc),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xfff4f6fc)),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 48)),
        ),
      ),
      home: StreamBuilder<User?>(
        stream: auth.authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final user = snapshot.data;
          return user == null
              ? SignInScreen(auth)
              : ChallengeScreen(
                  key: ValueKey(user.uid),
                  user: user,
                  quests: quests,
                  onSignOut: auth.logOut,
                );
        },
      ),
    );
  }
}
