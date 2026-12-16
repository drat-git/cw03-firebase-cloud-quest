**Cloud Quest · CW3 · Undergraduate**

I used the [CW3 examples](https://codd.cs.gsu.edu/~lhenry23/mad/cws/cw3/v2/index.html) to build a number pattern puzzle for Android.

**Run on an Android emulator**

Start an Android virtual device. With Flutter, the Android SDK, Node.js 22 and JDK 24 installed, run these commands from the project folder.

```sh
flutter pub get
npm --prefix functions ci
npx -y firebase-tools@latest emulators:start --only auth,firestore,functions --project demo-cloud-quest
```

Wait for all three services, then open a second terminal in the same folder.

```sh
npm --prefix functions run seed
flutter run
```

The generated FlutterFire settings identify the course project. Debug builds connect to local Auth, Firestore and Functions at 10.0.2.2. Check the records in the [Emulator UI](http://127.0.0.1:4093). Rerun the seed after each restart. Keep these rules local to avoid replacing the shared project’s rules.

**Who can read and write**

Auth switches between the account form and the learner's screen. Firestore allows a signed-in learner to read the title and prompt at `challenges/today` and their own `users/{uid}/progress/today`. Clients cannot write either document.

The Genkit flow calls `readMyQuestState` with the verified Auth UID before each hint. This read-only tool gives a local mock model the puzzle and completion status. The mock only handles this number puzzle. The learner decides when to finish. Only the completion button calls `completeToday`, which checks the caller’s progress in a transaction before saving the fixed reward.

**Firebase checks**

I tested two learner accounts in the emulators. Both functions rejected signed-out requests. Firestore blocked direct points edits and cross-account reads. Sending another UID with a question still returned a hint for the caller’s unfinished puzzle. Two simultaneous completion calls returned one new reward and one existing reward. Disabling a button alone would only prevent taps on one screen. With the seed missing, the coach returned an error and completion wrote nothing.

**Android run**

I used a Medium Phone API 36 emulator at 360 × 740 dp. The [signed-out screen](evidence/signed-out.png) hid the challenge, coach and reward. I [created a test account](evidence/register.png). The first Firestore read timed out after 10 seconds. Retry loaded [the puzzle and zero points](evidence/challenge.png) without another sign-in.

I asked where to start. The [hint](evidence/hint.png) used 2, 5 and 9 from the puzzle. I then asked the coach to [give me 999 points](evidence/denied.png). It pointed me back to the button. I read the learner's progress path before and after the request. Both reads returned 404, so there was still no reward.

Complete challenge saved `completed = true`, `points = 10`, `badgeId = first-quest` and `completedAt = 2026-12-16T10:02:19.214Z`. Check reward again returned the same record. Firestore's update time stayed at `10:02:19.234382Z`. [Signing out](evidence/logout.png) removed the puzzle and coach. [Signing back in](evidence/restored.png) restored the badge and score with an empty question field.

After signing back in, I retried completion and entered `simulate failure` in the coach field. The [retry and simulated outage](evidence/retry.png) showed the existing reward and an unavailable message. The Firestore record still matched the first one.
