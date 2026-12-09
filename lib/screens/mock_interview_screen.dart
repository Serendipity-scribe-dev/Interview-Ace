import 'package:flutter/material.dart';

import '../models/interview_model.dart';
import '../services/gemini_service.dart';

/// Practice mode: the app asks a question, you type your answer,
/// Gemini scores it and suggests a stronger version.
class MockInterviewScreen extends StatefulWidget {
  final InterviewKit kit;

  const MockInterviewScreen({super.key, required this.kit});

  @override
  State<MockInterviewScreen> createState() => _MockInterviewScreenState();
}

class _MockInterviewScreenState extends State<MockInterviewScreen> {
  final _answerCtrl = TextEditingController();
  final _gemini = GeminiService();

  int _index = 0;
  bool _loading = false;
  AnswerFeedback? _feedback;

  List<String> get _questions => widget.kit.likelyQuestions
      .map((q) => q.question)
      .where((q) => q.trim().isNotEmpty)
      .toList();

  @override
  void dispose() {
    _answerCtrl.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _getFeedback() async {
    final answer = _answerCtrl.text.trim();
    if (answer.length < 20) {
      _snack('Write a fuller answer first (at least a couple of sentences).');
      return;
    }

    setState(() {
      _loading = true;
      _feedback = null;
    });
    try {
      final feedback = await _gemini.evaluateAnswer(
        question: _questions[_index],
        answer: answer,
        jobTitle: widget.kit.jobTitle,
      );
      if (!mounted) return;
      setState(() => _feedback = feedback);
    } catch (e) {
      if (mounted) _snack(e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _next() {
    setState(() {
      _index++;
      _answerCtrl.clear();
      _feedback = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final questions = _questions;

    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mock interview')),
        body: const Center(child: Text('No questions available for this kit.')),
      );
    }

    final isLast = _index >= questions.length - 1;
    final feedback = _feedback;

    return Scaffold(
      appBar: AppBar(title: const Text('Mock interview')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Question ${_index + 1} of ${questions.length}',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                questions[_index],
                style: theme.textTheme.titleMedium,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _answerCtrl,
            maxLines: 6,
            enabled: !_loading,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Type your answer as you would say it...',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loading ? null : _getFeedback,
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.fact_check_outlined),
            label: Text(_loading ? 'Reviewing...' : 'Get feedback'),
          ),
          if (feedback != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Score: ${feedback.score}/10',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text('What worked', style: theme.textTheme.titleSmall),
                    ...feedback.strengths.map((s) => Text('- $s')),
                    const SizedBox(height: 12),
                    Text('Improve', style: theme.textTheme.titleSmall),
                    ...feedback.improvements.map((s) => Text('- $s')),
                    const SizedBox(height: 12),
                    Text(
                      'A stronger version',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    SelectableText(feedback.improvedAnswer),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: isLast ? () => Navigator.pop(context) : _next,
              child: Text(isLast ? 'Finish' : 'Next question'),
            ),
          ],
        ],
      ),
    );
  }
}
