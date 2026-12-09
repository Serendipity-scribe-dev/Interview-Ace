import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../models/interview_model.dart';

const String kGeminiModel = 'gemini-3.6-flash';

/// An error with a message that is safe to show to the user.
class GeminiException implements Exception {
  final String message;
  GeminiException(this.message);

  @override
  String toString() => message;
}

class GeminiService {
  // Created on first use (Firebase is already initialised in main()).
  // responseMimeType tells Gemini to answer with JSON only.
  late final GenerativeModel _model = FirebaseAI.googleAI().generativeModel(
    model: kGeminiModel,
    generationConfig: GenerationConfig(responseMimeType: 'application/json'),
  ); // delays the initialization until the variable is first accessed

  /// Main feature: resume + job description -> full interview kit.
  Future<InterviewKit> generateKit({
    required String resume,
    required String jobDescription,
    required String tone,
    required int seconds,
  }) async {
    final prompt = _buildKitPrompt(
      resume: _clip(resume),
      jobDescription: _clip(jobDescription),
      tone: tone,
      seconds: seconds,
    );
    final json = await _askForJson(prompt);
    return InterviewKit.fromJson(json);
  }

  /// Mock interview: score a typed answer and suggest improvements.
  Future<AnswerFeedback> evaluateAnswer({
    required String question,
    required String answer,
    required String jobTitle,
  }) async {
    final prompt =
        '''
You are a strict but kind interview coach. The candidate is interviewing for: $jobTitle.

QUESTION: $question

CANDIDATE'S ANSWER: ${_clip(answer, 3000)}

Judge clarity, relevance, structure and confidence.
Return ONLY a JSON object with exactly these keys:
{
  "score": integer from 1 to 10,
  "strengths": ["2-3 short points"],
  "improvements": ["2-3 short, specific points"],
  "improved_answer": "a stronger version of their answer, using only facts they gave"
}''';
    final json = await _askForJson(prompt);
    return AnswerFeedback.fromJson(json);
  }

  // ---------------------------------------------------------------------------

  String _buildKitPrompt({
    required String resume,
    required String jobDescription,
    required String tone,
    required int seconds,
  }) {
    return '''
You are an expert interview coach helping a fresher or job seeker prepare.

RULES
- Use ONLY facts found in the RESUME. Never invent employers, projects, numbers or skills.
- If an answer needs a detail the resume does not contain, write [ADD DETAIL] there.
- Tailor every answer to the JOB DESCRIPTION.
- Write in first person, in natural spoken English.
- Tone: $tone.
- Each spoken answer should take about $seconds seconds to say (roughly ${seconds * 2} words).

RESUME:
$resume

JOB DESCRIPTION:
$jobDescription

Return ONLY a JSON object with exactly these keys:
{
  "job_title": "role title from the job description",
  "company": "company name, or empty string if not stated",
  "tell_me_about_yourself": "answer",
  "why_hire_you": "answer",
  "why_this_company": "answer",
  "likely_questions": [ {"question": "...", "answer": "..."} ],
  "questions_to_ask": ["thoughtful questions the candidate can ask the interviewer"],
  "match": {
    "score": integer from 0 to 100 for how well the resume fits the job,
    "summary": "2 sentences",
    "matched_skills": ["skills in both resume and job description"],
    "missing_skills": ["skills the job wants that the resume lacks"],
    "resume_suggestions": [
      {
        "area": "one of: Summary, Skills, Experience, Projects, Education, Keywords, Formatting",
        "advice": "a specific change to make to the resume for THIS job description",
        "example": "a ready-to-use resume line or bullet; write [ADD DETAIL] where the candidate must fill in a real fact"
      }
    ]
  }
}
Give exactly 6 items in "likely_questions", exactly 6 in "questions_to_ask" and exactly 5 in "resume_suggestions".
Only suggest adding a skill or experience if it is plausible the candidate really has it. Never tell them to claim things they do not have.''';
  }

  Future<Map<String, dynamic>> _askForJson(String prompt) async {
    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text;
      if (text == null || text.trim().isEmpty) {
        throw GeminiException(
          'The AI returned an empty answer. Please try again.',
        );
      }
      return _decode(text);
    } on GeminiException {
      rethrow;
    } catch (e) {
      throw GeminiException(_friendlyError(e));
    }
  }

  /// Turns Gemini's text into a Map (also removes ```json fences if present).
  Map<String, dynamic> _decode(String raw) {
    var text = raw.trim();
    if (text.startsWith('```')) {
      text = text
          .replaceFirst(RegExp(r'^```(?:json)?'), '')
          .replaceFirst(RegExp(r'```$'), '')
          .trim();
    }
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // fall through to the error below
    }
    throw GeminiException(
      'Could not understand the AI response. Please try again.',
    );
  }

  String _friendlyError(Object e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('app check') ||
        msg.contains('403') ||
        msg.contains('permission')) {
      return 'Request blocked (App Check/permissions). Register the debug token in the Firebase console.';
    }
    if (msg.contains('429') || msg.contains('quota') || msg.contains('rate')) {
      return 'Too many requests right now (free-tier limit). Wait a minute and try again.';
    }
    if (msg.contains('not found') || msg.contains('404')) {
      return 'AI model not found. Update kGeminiModel in gemini_service.dart.';
    }
    if (msg.contains('socket') ||
        msg.contains('network') ||
        msg.contains('host lookup')) {
      return 'No internet connection.';
    }
    return 'Something went wrong: $e';
  }

  String _clip(String text, [int max = 12000]) =>
      text.length > max ? text.substring(0, max) : text;
}
