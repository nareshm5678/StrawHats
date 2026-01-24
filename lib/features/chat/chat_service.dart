import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  static const String _baseUrl = 'https://strawhats-production.up.railway.app/chat';

  static Future<String> sendMessage(String message) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final token = await user.getIdToken();
    final response = await http.post(
      Uri.parse('$_baseUrl/chat'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'message': message}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to send message: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['message'] as String? ?? 'Sorry, I could not understand that.';
  }
}
