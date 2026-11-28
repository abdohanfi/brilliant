import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

class AuthService {
  static File? _authFile;

  static Future<File> _file() async {
    if (_authFile != null) return _authFile!;
    final dir = await getApplicationDocumentsDirectory();
    _authFile = File('${dir.path}/captain_auth.json');
    return _authFile!;
  }

  static Future<bool> isConfigured() async {
    final file = await _file();
    if (!await file.exists()) return false;
    try {
      final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return (data['username']?.toString().isNotEmpty ?? false) &&
          (data['salt']?.toString().isNotEmpty ?? false) &&
          (data['passwordHash']?.toString().isNotEmpty ?? false);
    } catch (_) {
      return false;
    }
  }

  static Future<void> setup(String username, String password) async {
    final file = await _file();
    if (await isConfigured()) {
      throw Exception('Captain account is already configured on this device');
    }

    final cleanUsername = username.trim();
    if (cleanUsername.length < 3) {
      throw Exception('Username must be at least 3 characters');
    }
    if (password.length < 6) {
      throw Exception('Password must be at least 6 characters');
    }

    final salt = _makeSalt();
    final data = <String, dynamic>{
      'username': cleanUsername,
      'salt': salt,
      'passwordHash': _hash(password, salt),
    };
    await file.writeAsString(jsonEncode(data), flush: true);
  }

  static Future<void> login(String username, String password) async {
    final file = await _file();
    if (!await file.exists()) {
      throw Exception('Captain account is not configured yet');
    }

    try {
      final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final savedUsername = data['username']?.toString() ?? '';
      final salt = data['salt']?.toString() ?? '';
      final savedHash = data['passwordHash']?.toString() ?? '';

      final valid = username.trim() == savedUsername &&
          savedHash.isNotEmpty &&
          _hash(password, salt) == savedHash;
      if (!valid) throw Exception('Invalid username or password');
    } on FormatException {
      throw Exception('Login data on this device is damaged');
    }
  }

  static String _makeSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String _hash(String password, String salt) {
    return sha256.convert(utf8.encode('$salt:$password')).toString();
  }
}
