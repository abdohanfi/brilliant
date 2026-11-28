import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthService {
  // For Android emulator use 10.0.2.2. For a physical phone, replace this
  // at build time with --dart-define=BACKEND_URL=https://your-server.example
  static const String baseUrl = String.fromEnvironment(
    'BACKEND_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static Future<bool> isConfigured() async {
    final response = await http.get(Uri.parse('$baseUrl/status')).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw Exception('Backend status check failed (${response.statusCode})');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['configured'] == true;
  }

  static Future<void> setup(String username, String password) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/setup'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));
    final data = _decode(response.body);
    if (response.statusCode != 200) {
      throw Exception(data['detail']?.toString() ?? 'Setup failed');
    }
  }

  static Future<void> login(String username, String password) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));
    final data = _decode(response.body);
    if (response.statusCode != 200 || data['ok'] != true) {
      throw Exception(data['detail']?.toString() ?? 'Invalid username or password');
    }
  }

  static Future<String> requestPasswordReset(String username) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/forgot-password'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username}),
        )
        .timeout(const Duration(seconds: 15));
    final data = _decode(response.body);
    if (response.statusCode != 200) {
      throw Exception(data['detail']?.toString() ?? 'Could not send reset code');
    }
    return data['message']?.toString() ?? 'Reset code sent.';
  }

  static Future<String> verifyResetCode(String username, String code) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/verify-reset-code'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'code': code}),
        )
        .timeout(const Duration(seconds: 10));
    final data = _decode(response.body);
    if (response.statusCode != 200 || data['ok'] != true) {
      throw Exception(data['detail']?.toString() ?? 'Invalid reset code');
    }
    final token = data['reset_token']?.toString();
    if (token == null || token.isEmpty) throw Exception('Reset token was not returned');
    return token;
  }

  static Future<void> resetPassword(String resetToken, String newPassword) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/reset-password'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'reset_token': resetToken, 'new_password': newPassword}),
        )
        .timeout(const Duration(seconds: 12));
    final data = _decode(response.body);
    if (response.statusCode != 200 || data['ok'] != true) {
      throw Exception(data['detail']?.toString() ?? 'Password reset failed');
    }
  }

  static Map<String, dynamic> _decode(String body) {
    try {
      return Map<String, dynamic>.from(jsonDecode(body) as Map);
    } catch (_) {
      return <String, dynamic>{};
    }
  }
}
