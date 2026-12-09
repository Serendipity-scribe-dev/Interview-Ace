import 'package:flutter_test/flutter_test.dart';
import 'package:interview_ace/models/interview_model.dart';

void main() {
  test('InterviewKit parses AI JSON and tolerates missing fields', () {
    final kit = InterviewKit.fromJson({
      'job_title': 'Flutter Developer',
      'tell_me_about_yourself': 'Hi, I am a final-year student.',
      'likely_questions': [
        {'question': 'Q1', 'answer': 'A1'},
      ],
      'match': {
        'score': 140, // out of range on purpose
        'matched_skills': ['Dart'],
      },
    });

    expect(kit.jobTitle, 'Flutter Developer');
    expect(kit.likelyQuestions.length, 1);
    expect(kit.match.score, 100); // clamped to 100
    expect(kit.questionsToAsk, isEmpty); // missing key -> empty list
  });

  test('toJson then fromJson keeps the data', () {
    final original = InterviewKit.fromJson({
      'job_title': 'Data Analyst',
      'company': 'Acme',
      'why_hire_you': 'Because...',
      'questions_to_ask': ['What does success look like?'],
      'match': {'score': 72, 'summary': 'Good fit'},
    });

    final copy = InterviewKit.fromJson(original.toJson());

    expect(copy.id, original.id);
    expect(copy.company, 'Acme');
    expect(copy.match.score, 72);
    expect(copy.questionsToAsk.first, 'What does success look like?');
  });

  test('AnswerFeedback handles a score sent as text', () {
    final feedback = AnswerFeedback.fromJson({
      'score': '8',
      'strengths': ['Clear'],
    });
    expect(feedback.score, 8);
    expect(feedback.improvements, isEmpty);
  });
}
