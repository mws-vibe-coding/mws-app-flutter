import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({http.Client? client}) : _client = client ?? http.Client();

  static final Uri _sessionUri = Uri.https(
    'xmyworkspace.com',
    '/direct/session',
  );

  final http.Client _client;

  Future<String> signIn(String username, String password) async {
    late final http.Response response;

    try {
      response = await _client
          .post(
            _sessionUri,
            headers: const {'Accept': 'text/plain'},
            body: {'_username': username, '_password': password},
          )
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const AuthException(
        'Kết nối quá thời gian chờ. Vui lòng kiểm tra Internet và thử lại.',
      );
    } on http.ClientException {
      if (kIsWeb) {
        throw const AuthException(
          'Trình duyệt không thể truy cập API. Hãy kiểm tra kết nối; máy chủ '
          'API cần bật CORS để đăng nhập trên Web.',
        );
      }
      throw const AuthException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra Internet và thử lại.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final sessionCode = response.body.trim();
      if (sessionCode.isNotEmpty) {
        return sessionCode;
      }
      throw const AuthException('Máy chủ không trả về mã đăng nhập.');
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const AuthException(
        'Username hoặc Password không đúng. Hãy thử tài khoản demo/demo.',
      );
    }

    throw AuthException(
      'Đăng nhập thất bại (HTTP ${response.statusCode}). Vui lòng thử lại sau.',
    );
  }

  void close() {
    _client.close();
  }
}
