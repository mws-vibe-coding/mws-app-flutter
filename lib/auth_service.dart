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
  AuthService({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _sessionUri = _createSessionUri(baseUrl ?? _configuredBaseUrl);

  static const _configuredBaseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'https://xmyworkspace.com',
  );
  static const _requestTimeout = Duration(seconds: 15);

  static Uri _createSessionUri(String baseUrl) {
    final uri = Uri.parse(baseUrl);
    if ((uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw ArgumentError.value(
        baseUrl,
        'baseUrl',
        'Must be an HTTP(S) base URL without a query or fragment.',
      );
    }
    return uri.replace(path: '/direct/session');
  }

  final http.Client _client;
  final Uri _sessionUri;

  Future<String> signIn(String username, String password) async {
    late final http.Response response;

    try {
      response = await _client
          .post(
            _sessionUri,
            headers: const {
              'Accept': 'text/plain',
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: {'_username': username, '_password': password},
          )
          .timeout(_requestTimeout);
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

    if (kDebugMode) {
      debugPrint(
        '[AuthService] POST $_sessionUri: HTTP ${response.statusCode}; '
        'response body redacted (${response.bodyBytes.length} bytes)',
      );
    }

    if (response.statusCode == 201) {
      final sessionCode = response.body.trim();
      if (sessionCode.length == 36) {
        return sessionCode;
      }
      throw const AuthException(
        'Máy chủ trả về mã đăng nhập không hợp lệ. Vui lòng thử lại sau.',
      );
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const AuthException(
        'Username hoặc Password không đúng. Vui lòng kiểm tra lại.',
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
