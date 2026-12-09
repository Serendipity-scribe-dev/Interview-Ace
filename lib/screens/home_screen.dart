import 'package:flutter/material.dart';

import '../models/interview_model.dart';
import '../services/storage_service.dart';
import 'input_screen.dart';
import 'results_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key}); // it directly refers to the immediate parent class object

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = StorageService();
  List<InterviewKit> _kits = [];
  bool _loading = true;

  @override // adding my own instructions
  void initState() {
    super.initState();
    _loadKits(); // retrieving the saved interview kits
  }

  Future<void> _loadKits() async {
    final kits = await _storage.loadKits();
    if (!mounted) return;
    setState(() {
      _kits = kits;
      _loading = false;
    });
  }

  Future<void> _startNewKit() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InputScreen()),
    );
    _loadKits(); // refresh the saved list when we come back
  }

  Future<void> _openKit(InterviewKit kit) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResultsScreen(kit: kit)),
    );
    _loadKits();
  }

  Future<void> _deleteKit(InterviewKit kit) async {
    await _storage.deleteKit(kit.id);
    _loadKits();
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('InterviewAce')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.record_voice_over,
                    size: 40,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Ace your next interview',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add your resume and a job description. Get tailored answers, '
                    'a skill-match score, questions to ask, and a mock interview.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _startNewKit,
                    icon: const Icon(Icons.add),
                    label: const Text('Create interview kit'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Saved kits', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_kits.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('Nothing saved yet. Create your first kit above.'),
            )
          else
            ..._kits.map(
              (kit) => Card(
                child: ListTile(
                  leading: const Icon(Icons.work_outline),
                  title: Text(
                    kit.jobTitle.isEmpty ? 'Untitled role' : kit.jobTitle,
                  ),
                  subtitle: Text(
                    '${kit.company.isEmpty ? 'Company not stated' : kit.company}'
                    ' - ${_formatDate(kit.createdAt)} - match ${kit.match.score}%',
                  ),
                  trailing: IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _deleteKit(kit),
                  ),
                  onTap: () => _openKit(kit),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
