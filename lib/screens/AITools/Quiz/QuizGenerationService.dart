import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class QuizGenerationService {
  final GenerativeModel _model;

  QuizGenerationService(String apiKey)
    : _model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);

  static Future<QuizGenerationService> create() async {
    await dotenv.load(fileName: 'key.env');
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('Gemini API key not found in key.env');
    }
    return QuizGenerationService(apiKey);
  }

  Future<String> generateQuiz({
    required String inputText,
    required String subject,
    required String difficulty,
    required int numQuestions,
  }) async {
    try {
      // Starting quiz generation (verbose logs removed)

      final prompt = '''
Generate exactly $numQuestions multiple choice questions (MCQs) with 4 options each and specify the correct answer index (0-based) from the following study material. The subject is "$subject" and the difficulty is "$difficulty". Format the output as a JSON array of objects with fields: question, options (array), correctIndex (int). Only return the JSON array. Do not include any explanation or text before or after the JSON.

Material:
$inputText
''';
      final response = await _model.generateContent([Content.text(prompt)]);

      if (response.text == null || response.text!.isEmpty) {
        print('ERROR: Empty response from API');
        throw Exception('No quiz generated - empty response from API');
      }
      return response.text!;
    } catch (e) {
      print('ERROR in generateQuiz: $e');
      rethrow;
    }
  }
}
