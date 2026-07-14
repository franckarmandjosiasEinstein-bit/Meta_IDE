import 'dart:convert';
import 'package:http/http.dart' as http;

class LLMClient {
  static const String _endpoint = 'https://api.groq.com/openai/v1/chat/completions';
  final String apiKey;

  LLMClient({required this.apiKey});

  Future<String> query({
    required String systemPrompt,
    required String userMessage,
    // 🚨 CORRIGÉ GRÂCE À TON SCRIPT PYTHON : On passe sur Llama 3.3 !
    String model = 'llama-3.3-70b-versatile',
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse(_endpoint),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': model,
              'messages': [
                {'role': 'system', 'content': systemPrompt},
                {'role': 'user', 'content': userMessage},
              ],
              'response_format': {'type': 'json_object'},
              'temperature': 0.1, 
            }),
          )
          .timeout(const Duration(seconds: 45));

      if (response.statusCode != 200) {
        throw Exception(
          'Erreur API Llama (${response.statusCode}): ${response.body}',
        );
      }

      final Map<String, dynamic> decoded = jsonDecode(response.body);
      final String? content = decoded['choices']?[0]['message']['content'] as String?;

      if (content == null || content.isEmpty) {
        throw Exception('Réponse du LLM vide ou corrompue.');
      }

      return content;
    } catch (e) {
      rethrow;
    }
  }
}