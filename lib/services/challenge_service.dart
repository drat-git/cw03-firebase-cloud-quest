import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

class ChallengeService {
  ChallengeService(this.db, this.functions);
  final FirebaseFirestore db;
  final FirebaseFunctions functions;

  Future<Map<String, dynamic>> loadToday(String uid) async {
    const options = GetOptions(source: Source.server);
    final challenge = await db.doc('challenges/today').get(options);
    if (!challenge.exists) {
      throw StateError('No challenge today.');
    }
    final progress = await db.doc('users/$uid/progress/today').get(options);
    return {'challenge': challenge.data(), 'progress': progress.data()};
  }

  Future<Map<String, dynamic>> completeChallenge() async {
    final result = await functions
        .httpsCallable('completeToday')
        .call<Map<String, dynamic>>({'challengeId': 'today'});
    return result.data;
  }

  Future<String> getQuestHint(String question) async {
    final result = await functions
        .httpsCallable('askQuestCoach')
        .call<Map<String, dynamic>>({'question': question.trim()});
    return result.data['reply'] as String;
  }
}
