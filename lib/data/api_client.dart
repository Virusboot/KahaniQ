import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  ApiClient({String? baseUrl})
      : baseUrl = baseUrl ??
            (const String.fromEnvironment('API_BASE_URL').isNotEmpty
                ? const String.fromEnvironment('API_BASE_URL')
                : const String.fromEnvironment(
                    'KAHANIQ_API_URL',
                    defaultValue: 'http://10.0.2.2:3000',
                  )) {
    if (kReleaseMode &&
        (!this.baseUrl.startsWith('https://') ||
            this.baseUrl.contains('10.0.2.2') ||
            this.baseUrl.contains('localhost'))) {
      throw StateError(
        'Release builds require HTTPS API_BASE_URL via --dart-define=API_BASE_URL=https://...',
      );
    }
  }

  final String baseUrl;
  String? _accessToken;

  static const _tokenKey = 'kahaniq_access_token';

  bool get isLoggedIn => _accessToken != null && _accessToken!.isNotEmpty;

  Future<void> restoreToken() async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken = prefs.getString(_tokenKey);
  }

  void setToken(String? token) {
    _accessToken = token;
    SharedPreferences.getInstance().then((prefs) {
      if (token == null || token.isEmpty) {
        prefs.remove(_tokenKey);
      } else {
        prefs.setString(_tokenKey, token);
      }
    });
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_accessToken != null) 'Authorization': 'Bearer $_accessToken',
      };

  Future<dynamic> get(String path) async {
    final response = await http
        .get(Uri.parse('$baseUrl$path'), headers: _headers)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    }
    throw Exception('GET $path failed (${response.statusCode})');
  }

  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl$path'),
          headers: _headers,
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 60));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    }
    throw Exception('POST $path failed (${response.statusCode})');
  }
}
