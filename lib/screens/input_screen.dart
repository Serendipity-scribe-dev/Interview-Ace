import 'package:flutter/material.dart';

import '../services/document_service.dart';
import '../services/gemini_service.dart';
import '../services/storage_service.dart';
import 'results_screen.dart';

/// Step screen: resume (PDF/DOCX) + job description (PDF/DOCX or pasted)
/// + options, then "Generate".
class InputScreen extends StatefulWidget {
  const InputScreen({super.key});

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  final _jdCtrl = TextEditingController();
  final _documents = DocumentService();
  final _gemini = GeminiService();
  final _storage = StorageService();

  static const _tones = ['Confident', 'Humble', 'Formal', 'Friendly'];
  String _tone = 'Confident';
  int _seconds = 60;

  PickedDocument? _resume; // set after a resume file is read
  String? _jdFileName; // set after a job description file is read

  bool _pickingResume = false;
  bool _pickingJd = false;
  bool _loading = false;

  bool get _busy => _loading || _pickingResume || _pickingJd;

  @override
  void dispose() {
    _jdCtrl.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------------------------------------------------- file picking --

  Future<void> _pickResume() async {
    setState(() => _pickingResume = true);
    try {
      final doc = await _documents.pickDocument();
      if (doc != null && mounted) setState(() => _resume = doc);
    } on DocumentException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Could not open the file: $e');
    } finally {
      if (mounted) setState(() => _pickingResume = false);
    }
  }

  Future<void> _pickJobDescription() async {
    setState(() => _pickingJd = true);
    try {
      final doc = await _documents.pickDocument();
      if (doc != null && mounted) {
        setState(() {
          _jdCtrl.text = doc.text; // shown in the box so it can be edited
          _jdFileName = doc.name;
        });
      }
    } on DocumentException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Could not open the file: $e');
    } finally {
      if (mounted) setState(() => _pickingJd = false);
    }
  }

  void _removeResume() => setState(() => _resume = null);

  void _removeJobDescription() {
    setState(() {
      _jdFileName = null;
      _jdCtrl.clear();
    });
  }

  // -------------------------------------------------------------- generate --

  Future<void> _generate() async {
    final resume = _resume?.text.trim() ?? '';
    final jd = _jdCtrl.text.trim();

    if (resume.isEmpty) {
      _snack('Please upload your resume (PDF or DOCX).');
      return;
    }
    if (resume.length < 100) {
      _snack('Your resume looks too short. Please upload the full resume.');
      return;
    }
    if (jd.length < 100) {
      _snack('Please upload or paste the full job description.');
      return;
    }

    setState(() => _loading = true);
    try {
      final kit = await _gemini.generateKit(
        resume: resume,
        jobDescription: jd,
        tone: _tone,
        seconds: _seconds,
      );
      await _storage.saveKit(kit);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ResultsScreen(kit: kit)),
      );
    } catch (e) {
      _snack(e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ------------------------------------------------------------------- UI ---

  Widget _uploadButton({
    required String label,
    required bool working,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _busy ? null : onPressed,
        icon: working
            ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
            : const Icon(Icons.upload_file),
        label: Text(working ? 'Reading file...' : label),
      ),
    );
  }

  /// Card shown after a resume is read: file name, word count, text preview.
  Widget _resumeCard(PickedDocument resume) {
    final preview = resume.text.length > 600
        ? '${resume.text.substring(0, 600)}...'
        : resume.text;

    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(resume.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${resume.wordCount} words read - tap to replace'),
            onTap: _busy ? null : _pickResume,
            trailing: IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.close),
              onPressed: _busy ? null : _removeResume,
            ),
          ),
          ExpansionTile(
            shape: const Border(),
            collapsedShape: const Border(),
            title: const Text('Preview extracted text'),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [SelectableText(preview)],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resume = _resume;

    return Scaffold(
      appBar: AppBar(title: const Text('New interview kit')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Resume: upload only
          Text('1. Your resume', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (resume == null)
            _uploadButton(
              label: 'Upload resume (PDF or DOCX)',
              working: _pickingResume,
              onPressed: _pickResume,
            )
          else
            _resumeCard(resume),

          const SizedBox(height: 24),

          // 2. Job description: upload or paste
          Text('2. Job description', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          _uploadButton(
            label: 'Upload job description (PDF or DOCX)',
            working: _pickingJd,
            onPressed: _pickJobDescription,
          ),
          if (_jdFileName != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  avatar: const Icon(Icons.description_outlined, size: 18),
                  label: Text(_jdFileName!),
                  deleteButtonTooltipMessage: 'Remove file and text',
                  onDeleted: _busy ? null : _removeJobDescription,
                ),
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _jdCtrl,
            minLines: 8,
            maxLines: null,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Or paste the job description here',
            ),
          ),

          const SizedBox(height: 24),

          // 3. Style
          Text('3. Style', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _tones
                .map((t) => ChoiceChip(
              label: Text(t),
              selected: _tone == t,
              onSelected: (_) => setState(() => _tone = t),
            ))
                .toList(),
          ),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 30, label: Text('30 s')),
              ButtonSegment(value: 60, label: Text('60 s')),
              ButtonSegment(value: 90, label: Text('90 s')),
            ],
            selected: {_seconds},
            onSelectionChanged: (s) => setState(() => _seconds = s.first),
          ),

          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _busy ? null : _generate,
            icon: _loading
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.auto_awesome),
            label: Text(_loading ? 'Generating...' : 'Generate my answers'),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Gemini is reading your resume. This can take 10-20 seconds.',
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}