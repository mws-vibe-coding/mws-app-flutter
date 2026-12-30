import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'site.dart';

class SiteException implements Exception {
  const SiteException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Phiên đăng nhập không còn hiệu lực; người dùng cần đăng nhập lại.
class SessionExpiredException extends SiteException {
  const SessionExpiredException()
    : super('Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.');
}

class SiteService {
  SiteService({required http.Client client, String? baseUrl})
    : _client = client,
      _sitesUri = createApiUri('/direct/site.json', baseUrl: baseUrl);

  static const _requestTimeout = Duration(seconds: 15);

  final http.Client _client;
  final Uri _sitesUri;

  /// Lấy các site mà chủ của phiên [sessionId] đã tham gia.
  Future<List<Site>> fetchJoinedSites(String sessionId) async {
    // Trình duyệt cấm tự đặt header Cookie và chỉ tự gửi cookie khi cùng
    // origin. Nếu vẫn gọi, server coi là khách và trả danh sách rỗng.
    if (kIsWeb && Uri.base.origin != _sitesUri.origin) {
      throw const SiteException(
        'Bản Web chưa tải được danh sách site vì trình duyệt không gửi phiên '
        'đăng nhập đến máy chủ khác địa chỉ. Hãy dùng ứng dụng Android, iOS '
        'hoặc Windows.',
      );
    }

    late final http.Response response;
    try {
      response = await _client
          .get(
            _sitesUri,
            headers: {
              'Accept': 'application/json',
              // Server cho phép cache 10 phút; tránh nhận dữ liệu của phiên cũ.
              'Cache-Control': 'no-cache',
              if (!kIsWeb) 'Cookie': 'JSESSIONID=$sessionId',
            },
          )
          .timeout(_requestTimeout);
    } on TimeoutException {
      throw const SiteException(
        'Kết nối quá thời gian chờ. Vui lòng kiểm tra Internet và thử lại.',
      );
    } on http.ClientException {
      throw const SiteException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra Internet và thử lại.',
      );
    }

    if (kDebugMode) {
      debugPrint('[SiteService] GET $_sitesUri: HTTP ${response.statusCode}');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SiteException(
        'Không tải được danh sách site (HTTP ${response.statusCode}). '
        'Vui lòng thử lại sau.',
      );
    }
    if (_startedAnotherSession(response, sessionId)) {
      throw const SessionExpiredException();
    }

    try {
      return parseSiteCollection(utf8.decode(response.bodyBytes));
    } on FormatException catch (error) {
      if (kDebugMode) {
        debugPrint('[SiteService] Invalid response: ${error.message}');
      }
      throw const SiteException(
        'Máy chủ trả về danh sách site không đúng định dạng. '
        'Vui lòng thử lại sau.',
      );
    }
  }

  /// Khi phiên hết hạn, server không báo lỗi mà trả HTTP 200, danh sách rỗng và
  /// cấp JSESSIONID của một phiên khách mới. Cookie có dạng
  /// `<session-id>.<server-id>`; server có thể cấp lại cookie cho cùng phiên.
  static bool _startedAnotherSession(http.Response response, String sessionId) {
    final cookie = RegExp(
      r'(?:^|[,\s])JSESSIONID=([^;,.\s]+)',
    ).firstMatch(response.headers['set-cookie'] ?? '');
    return cookie != null && cookie.group(1) != sessionId;
  }
}
