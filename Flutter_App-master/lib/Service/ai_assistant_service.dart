import 'dart:convert';
import 'package:http/http.dart' as http;

class AIAssistantService {
  final String _backendUrl = 'http://192.168.8.127:5004/chat';

  AIAssistantService();

  Future<String> sendMessage(String text, {String? email}) async {
    try {
      final response = await http.post(
        Uri.parse(_backendUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'message': text,
          'email': email ?? 'unknown@example.com',
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        return data['response'] ?? 'Received an empty response from the AI.';
      } else {
        return 'The AI Server returned an error: ${response.statusCode}';
      }
    } catch (e) {
      return 'Error connecting to the Local AI Assistant: $e\nMake sure the Python backend is running at $_backendUrl.';
    }
  }
}