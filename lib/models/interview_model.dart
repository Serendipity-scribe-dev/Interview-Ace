// Data classes used across the app. Each one can be built from JSON
// (what Gemini returns / what we saved) and turned back into JSON (to save).
// converts json to dart objects but to store we need json format so it converts again
List<String> _toStringList(dynamic value) {
  if (value is List) return value.map((e) => e.toString()).toList();
  return []; //json to list
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '') ?? 0; // only calls func if value is not null
} // json to int

/// One interview question with its suggested answer.
class QA {
  final String question; // value can be assigned only once
  final String answer;

  const QA({required this.question, required this.answer}); // required makes a parameter compulsory

  factory QA.fromJson(Map<String, dynamic> json) => QA(
    question: (json['question'] ?? '').toString(),
    answer: (json['answer'] ?? '').toString(),
  );

  Map<String, dynamic> toJson() => {'question': question, 'answer': answer};
}

/// One concrete tip for improving the resume for a job.
class ResumeSuggestion {
  final String area; // e.g. Skills, Projects, Summary
  final String advice;
  final String example; // a sample line the user can adapt

  const ResumeSuggestion({
    required this.area,
    required this.advice,
    required this.example,
  });

  factory ResumeSuggestion.fromJson(Map<String, dynamic> json) =>
      ResumeSuggestion(
        area: (json['area'] ?? '').toString(),
        advice: (json['advice'] ?? '').toString(),
        example: (json['example'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() =>
      {'area': area, 'advice': advice, 'example': example};
}

/// How well the resume matches the job description.
class MatchReport {
  final int score; // 0 - 100
  final String summary;
  final List<String> matchedSkills;
  final List<String> missingSkills;
  final List<ResumeSuggestion> suggestions;

  const MatchReport({
    required this.score,
    required this.summary,
    required this.matchedSkills,
    required this.missingSkills,
    this.suggestions = const [],
  });

  factory MatchReport.fromJson(Map<String, dynamic> json) {
    final rawSuggestions = json['resume_suggestions'];
    return MatchReport(
      score: _toInt(json['score']).clamp(0, 100).toInt(),
      summary: (json['summary'] ?? '').toString(),
      matchedSkills: _toStringList(json['matched_skills']),
      missingSkills: _toStringList(json['missing_skills']),
      suggestions: rawSuggestions is List
          ? rawSuggestions
          .whereType<Map>()
          .map((e) => ResumeSuggestion.fromJson(Map<String, dynamic>.from(e)))
          .toList()
          : [],
    );
  }

  Map<String, dynamic> toJson() => {
    'score': score,
    'summary': summary,
    'matched_skills': matchedSkills,
    'missing_skills': missingSkills,
    'resume_suggestions': suggestions.map((s) => s.toJson()).toList(),
  };
}

/// Everything generated for one resume + job description.
class InterviewKit {
  final String id;
  final DateTime createdAt;
  final String jobTitle;
  final String company;
  final String tellMeAboutYourself;
  final String whyHireYou;
  final String whyThisCompany;
  final List<QA> likelyQuestions;
  final List<String> questionsToAsk;
  final MatchReport match;

  const InterviewKit({
    required this.id,
    required this.createdAt,
    required this.jobTitle,
    required this.company,
    required this.tellMeAboutYourself,
    required this.whyHireYou,
    required this.whyThisCompany,
    required this.likelyQuestions,
    required this.questionsToAsk,
    required this.match,
  });

  /// Works for both Gemini's JSON (no id / date yet) and our saved JSON.
  factory InterviewKit.fromJson(Map<String, dynamic> json) {
    final rawQuestions = json['likely_questions'];
    final rawMatch = json['match'];

    return InterviewKit(
      id:
          json['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      jobTitle: (json['job_title'] ?? '').toString(),
      company: (json['company'] ?? '').toString(),
      tellMeAboutYourself: (json['tell_me_about_yourself'] ?? '').toString(),
      whyHireYou: (json['why_hire_you'] ?? '').toString(),
      whyThisCompany: (json['why_this_company'] ?? '').toString(),
      likelyQuestions: rawQuestions is List
          ? rawQuestions
                .whereType<Map>()
                .map((e) => QA.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : [],
      questionsToAsk: _toStringList(json['questions_to_ask']),
      match: MatchReport.fromJson(
        rawMatch is Map ? Map<String, dynamic>.from(rawMatch) : {},
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'created_at': createdAt.toIso8601String(),
    'job_title': jobTitle,
    'company': company,
    'tell_me_about_yourself': tellMeAboutYourself,
    'why_hire_you': whyHireYou,
    'why_this_company': whyThisCompany,
    'likely_questions': likelyQuestions.map((q) => q.toJson()).toList(),
    'questions_to_ask': questionsToAsk,
    'match': match.toJson(),
  };
}

/// AI feedback on an answer typed in the mock interview.
class AnswerFeedback {
  final int score; // 1 - 10
  final List<String> strengths;
  final List<String> improvements;
  final String improvedAnswer;

  const AnswerFeedback({
    required this.score,
    required this.strengths,
    required this.improvements,
    required this.improvedAnswer,
  });

  factory AnswerFeedback.fromJson(Map<String, dynamic> json) => AnswerFeedback(
    score: _toInt(json['score']).clamp(0, 10).toInt(),
    strengths: _toStringList(json['strengths']),
    improvements: _toStringList(json['improvements']),
    improvedAnswer: (json['improved_answer'] ?? '').toString(),
  );
}
