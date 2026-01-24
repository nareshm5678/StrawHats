import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  static const List<String> _baseUrls = [
    'https://strawhats-production.up.railway.app',
  ];

  static Future<String> sendMessage(String message) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final token = await user.getIdToken();
    Object? lastError;

    for (final baseUrl in _baseUrls) {
      try {
        final response = await http
            .post(
              Uri.parse('$baseUrl/chat'),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $token',
              },
              body: jsonEncode({'message': message}),
            )
            .timeout(const Duration(seconds: 20));

        if (response.statusCode != 200) {
          throw Exception('HTTP ${response.statusCode}: ${response.body}');
        }

        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return decoded['message'] as String? ?? 'Sorry, I could not understand that.';
        }

        if (decoded is Map) {
          final msg = decoded['message'];
          if (msg is String && msg.isNotEmpty) return msg;
        }

        return 'Sorry, I could not understand that.';
      } on TimeoutException catch (e) {
        lastError = e;
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception('Chat backend unreachable. ${lastError ?? ''}'.trim());
  }
}
