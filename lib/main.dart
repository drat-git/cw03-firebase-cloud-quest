import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/challenge_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = kDebugMode
      ? await Firebase.initializeApp(demoProjectId: 'demo-cloud-quest')
      : await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
  final auth = FirebaseAuth.instanceFor(app: app);
  final db = FirebaseFirestore.instanceFor(app: app);
  final functions = FirebaseFunctions.instanceFor(app: app);

  if (kDebugMode) {
    const host = '10.0.2.2';
    await auth.useAuthEmulator(host, 9193);
    db.useFirestoreEmulator(host, 8283);
    functions.useFunctionsEmulator(host, 5093);
  }

  runApp(CloudQuestApp(AuthService(auth), ChallengeService(db, functions)));
}
