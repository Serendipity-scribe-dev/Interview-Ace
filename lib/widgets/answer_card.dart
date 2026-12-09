import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A card showing a title, a selectable answer and a Copy button.
class AnswerCard extends StatelessWidget {
  final String title;
  final String answer;

  const AnswerCard({super.key, required this.title, required this.answer});

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: answer));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SelectableText(answer.isEmpty ? '-' : answer),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _copy(context),
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
