import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/interview_model.dart';
import '../widgets/answer_card.dart';
import '../widgets/skill_chip.dart';
import 'mock_interview_screen.dart';

/// Shows a generated kit in three tabs: Answers, Match, Ask them.
class ResultsScreen extends StatelessWidget {
  final InterviewKit kit;

  const ResultsScreen({super.key, required this.kit});

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
  }

  bool get _needsDetails {
    final all = [
      kit.tellMeAboutYourself,
      kit.whyHireYou,
      kit.whyThisCompany,
      ...kit.likelyQuestions.map((q) => q.answer),
    ].join(' ');
    return all.contains('[ADD DETAIL]');
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            kit.jobTitle.isEmpty ? 'Your interview kit' : kit.jobTitle,
          ),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Answers'),
              Tab(text: 'Match'),
              Tab(text: 'Ask them'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => MockInterviewScreen(kit: kit)),
          ),
          icon: const Icon(Icons.mic_none),
          label: const Text('Mock interview'),
        ),
        body: TabBarView(
          children: [
            _answersTab(context),
            _matchTab(context),
            _askTab(context),
          ],
        ),
      ),
    );
  }

  Widget _answersTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        if (_needsDetails)
          Card(
            color: Theme.of(context).colorScheme.tertiaryContainer,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Some answers contain [ADD DETAIL]. Replace them with your real '
                'experience before the interview. The AI never invents facts.',
              ),
            ),
          ),
        const SizedBox(height: 8),
        AnswerCard(
          title: 'Tell me about yourself',
          answer: kit.tellMeAboutYourself,
        ),
        AnswerCard(title: 'Why should we hire you?', answer: kit.whyHireYou),
        AnswerCard(title: 'Why this company?', answer: kit.whyThisCompany),
        const SizedBox(height: 8),
        Text('Likely questions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        ...kit.likelyQuestions.map(
          (qa) => AnswerCard(title: qa.question, answer: qa.answer),
        ),
      ],
    );
  }

  Widget _matchTab(BuildContext context) {
    final match = kit.match;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 90),
      children: [
        Center(
          child: SizedBox(
            width: 130,
            height: 130,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 130,
                  height: 130,
                  child: CircularProgressIndicator(
                    value: match.score / 100,
                    strokeWidth: 10,
                  ),
                ),
                Text('${match.score}%', style: theme.textTheme.headlineMedium),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(match.summary, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        Text('Skills you match', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: match.matchedSkills
              .map((s) => SkillChip(label: s, matched: true))
              .toList(),
        ),
        const SizedBox(height: 24),
        Text('Skills to work on', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: match.missingSkills
              .map((s) => SkillChip(label: s, matched: false))
              .toList(),
        ),
        const SizedBox(height: 32),
        Text('Improve your resume for this job',
            style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('Only add what is true for you.', style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        if (match.suggestions.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No resume tips were saved for this kit. Create a new kit to get them.',
              ),
            ),
          )
        else
          ...match.suggestions.map((s) => _suggestionCard(context, s)),
      ],
    );
  }

  Widget _suggestionCard(BuildContext context, ResumeSuggestion s) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lightbulb_outline, size: 20),
                const SizedBox(width: 8),
                Text(
                  s.area.isEmpty ? 'Tip' : s.area,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(s.advice),
            if (s.example.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(s.example),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _copy(context, s.example),
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copy example'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _askTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        const Text('Smart questions you can ask the interviewer:'),
        const SizedBox(height: 8),
        ...kit.questionsToAsk.map(
          (q) => Card(
            child: ListTile(
              leading: const Icon(Icons.help_outline),
              title: Text(q),
              trailing: IconButton(
                tooltip: 'Copy',
                icon: const Icon(Icons.copy, size: 20),
                onPressed: () => _copy(context, q),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
