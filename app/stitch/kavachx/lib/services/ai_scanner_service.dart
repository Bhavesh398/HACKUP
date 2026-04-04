import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class AiScannerService {
  static const String _apiKey = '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';
  static const String _baseUrl = 'https://openrouter.ai/api/v1/chat/completions';
  static const String _model = 'qwen/qwen-2.5-72b-instruct'; // Fallback to a stable qwen model if 3.6-plus is unavailable

  static Future<Map<String, dynamic>> analyzeContext({
    required String content,
    String? sender,
    List<String> urlResults = const [],
  }) async {
    final systemPrompt = '''
You are KavachX AI, a professional Cybersecurity Phishing Detection model.
Analyze the following message (Email/SMS) for phishing, smishing, or social engineering attempts.
Consider the sender, the message content, and any URL scan results provided.

URL Scan Results (if any): ${urlResults.join(', ')}

Return ONLY a valid JSON object with:
{
  "score": (int 0-100, where 100 is definitely phishing),
  "verdict": ("safe", "suspicious", or "phishing"),
  "reasons": ["list of specific reasons for this verdict"],
  "confidence": (double 0.0-1.0)
}
''';

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/json',
          'HTTP-Referer': 'https://kavachx.app', // Optional for OpenRouter
          'X-Title': 'KavachX App',
        },
        body: jsonEncode({
          'model': 'qwen/qwen-2.5-72b-instruct', // Using standard Qwen 2.5 for reliability
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': 'Sender: $sender\nContent: $content'}
          ],
          'response_format': {'type': 'json_object'},
          'extra_body': {'reasoning': {'enabled': true}}
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final aiContent = data['choices'][0]['message']['content'];
        return jsonDecode(aiContent);
      } else {
        debugPrint('OpenRouter Error: ${response.body}');
        throw Exception('AI Analysis Failed');
      }
    } catch (e) {
      debugPrint('AI Service Exception: $e');
      rethrow;
    }
  }
}
