import 'package:cloud_quest/screens/challenge_screen.dart';
import 'package:cloud_quest/screens/sign_in_screen.dart';
import 'package:cloud_quest/services/auth_service.dart';
import 'package:cloud_quest/services/challenge_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class TestAuth extends Fake implements AuthService {}

class Learner extends Fake implements User {
  @override
  String get uid => 'learner';

  @override
  String get email => 'learner@example.test';
}

class TestQuest extends Fake implements ChallengeService {
  bool missing = false;
  int calls = 0;

  @override
  Future<Map<String, dynamic>> loadToday(String uid) async {
    if (missing) throw StateError('Missing');
    return {
      'challenge': {'title': 'Pattern', 'prompt': 'What comes next?'},
      'progress': null,
    };
  }

  @override
  Future<Map<String, dynamic>> completeChallenge() async {
    calls++;
    return {
      'completed': true,
      'points': 10,
      'badgeId': 'first-quest',
      'alreadyCompleted': calls > 1,
    };
  }
}

void main() {
  testWidgets('Signed-out form validates both fields and gates the quest', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: SignInScreen(TestAuth())));
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Enter a valid email.'), findsOneWidget);
    expect(find.text('Use at least 6 characters.'), findsOneWidget);
    expect(find.text('Quest Coach'), findsNothing);
    expect(find.text('Complete challenge'), findsNothing);
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('A missing challenge can be retried on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = TestQuest()..missing = true;
    await tester.pumpWidget(
      MaterialApp(
        home: ChallengeScreen(
          user: Learner(),
          quests: service,
          onSignOut: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('There is no challenge for today yet.'), findsOneWidget);
    service.missing = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Pattern'), findsOneWidget);
    expect(service.calls, 0);
    await tester.tap(find.text('Complete challenge'));
    await tester.pumpAndSettle();
    expect(find.textContaining('10 points'), findsOneWidget);
    await tester.tap(find.text('Check reward again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Already completed'), findsOneWidget);
    expect(find.textContaining('10 points'), findsOneWidget);
    expect(service.calls, 2);
  });
}
