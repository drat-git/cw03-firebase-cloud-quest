import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/challenge_service.dart';

class ChallengeScreen extends StatefulWidget {
  const ChallengeScreen({
    super.key,
    required this.user,
    required this.quests,
    required this.onSignOut,
  });
  final User user;
  final ChallengeService quests;
  final Future<void> Function() onSignOut;

  @override
  State<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends State<ChallengeScreen> {
  final question = TextEditingController();
  Map<String, dynamic>? challenge;
  Map<String, dynamic>? progress;
  bool loading = true;
  bool asking = false;
  bool completing = false;
  String? loadError;
  String? reply;
  String? result;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    question.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      loadError = null;
    });
    try {
      final today = await widget.quests.loadToday(widget.user.uid);
      if (!mounted) return;
      challenge = today['challenge'];
      progress = today['progress'];
    } on StateError {
      loadError = 'There is no challenge for today yet.';
    } on FirebaseException {
      loadError = 'Could not load your quest. Check your connection.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> getHint() async {
    FocusScope.of(context).unfocus();
    if (question.text.trim().isEmpty) {
      setState(() => reply = 'Enter a question first.');
      return;
    }
    setState(() {
      asking = true;
      reply = null;
    });
    try {
      final hint = await widget.quests.getQuestHint(question.text);
      if (mounted) setState(() => reply = hint);
    } on FirebaseFunctionsException {
      if (mounted) {
        setState(() => reply = 'The coach is unavailable. Try again.');
      }
    } finally {
      if (mounted) setState(() => asking = false);
    }
  }

  Future<void> complete() async {
    FocusScope.of(context).unfocus();
    setState(() {
      completing = true;
      result = null;
    });
    try {
      final reward = await widget.quests.completeChallenge();
      if (!mounted) return;
      setState(() {
        progress = reward;
        result = reward['alreadyCompleted']
            ? 'Already completed. Your reward stayed the same.'
            : 'Quest complete! You earned the First Quest badge.';
        reply = null;
      });
    } on FirebaseFunctionsException {
      if (mounted) {
        setState(() => result = 'Could not confirm your reward. Try again.');
      }
    } finally {
      if (mounted) setState(() => completing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Cloud Quest',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: widget.onSignOut,
            child: const Text('Sign out'),
          ),
        ],
      ),
      body: SafeArea(child: buildBody(context)),
    );
  }

  Widget buildBody(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (loadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(loadError!, textAlign: TextAlign.center),
            TextButton(onPressed: load, child: const Text('Retry')),
          ],
        ),
      );
    }
    final theme = Theme.of(context);
    final completed = progress?['completed'] == true;
    final busy = asking || completing;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
      children: [
        Text('Signed in as ${widget.user.email ?? widget.user.uid}'),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: const Color(0xff203e86),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TODAY’S CHALLENGE',
                  style: TextStyle(
                    color: Color(0xffccdcff),
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  challenge!['title'],
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  challenge!['prompt'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(
              completed ? Icons.emoji_events : Icons.emoji_events_outlined,
              color: completed
                  ? const Color(0xff986000)
                  : theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${progress?['points'] ?? 0} points  ·  ${progress?['badgeId'] == 'first-quest' ? 'First Quest' : 'No badge yet'}',
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy ? null : complete,
          child: Text(
            completing
                ? 'Checking…'
                : completed
                ? 'Check reward again'
                : 'Complete challenge',
          ),
        ),
        if (result != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(result!, textAlign: TextAlign.center),
          ),
        const Divider(height: 32),
        Text(
          'Quest Coach',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: question,
          maxLength: 300,
          maxLines: 2,
          minLines: 1,
          enabled: !busy,
          decoration: const InputDecoration(labelText: 'Ask for a hint'),
        ),
        OutlinedButton.icon(
          onPressed: busy ? null : getHint,
          icon: const Icon(Icons.lightbulb_outline),
          label: Text(asking ? 'Thinking…' : 'Get hint'),
        ),
        if (reply != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(reply!, style: theme.textTheme.bodyLarge),
          ),
      ],
    );
  }
}
