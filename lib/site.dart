import 'dart:convert';

/// Một site mà tài khoản đã tham gia.
class Site {
  const Site({
    required this.id,
    required this.title,
    required this.shortDescription,
    required this.description,
    required this.htmlDescription,
    required this.contactName,
    required this.contactEmail,
    required this.pages,
  });

  factory Site.fromJson(Object? json, String path) {
    final map = _object(json, path);
    final pages = map['sitePages'];
    return Site(
      id: _id(map, path),
      title: _string(map, 'title', path) ?? '',
      shortDescription: _string(map, 'shortDescription', path) ?? '',
      description: _string(map, 'description', path) ?? '',
      htmlDescription: _string(map, 'htmlDescription', path) ?? '',
      contactName: _string(map, 'contactName', path) ?? '',
      contactEmail: _string(map, 'contactEmail', path),
      pages: pages == null
          ? const []
          : _list(pages, '$path.sitePages', SitePage.fromJson),
    );
  }

  final String id;
  final String title;
  final String shortDescription;
  final String description;
  final String htmlDescription;
  final String contactName;
  final String? contactEmail;
  final List<SitePage> pages;
}

/// Một trang/công cụ trong site.
class SitePage {
  const SitePage({required this.id, required this.title, required this.url});

  factory SitePage.fromJson(Object? json, String path) {
    final map = _object(json, path);
    final url = _string(map, 'url', path) ?? '';
    return SitePage(
      id: _id(map, path),
      title: _string(map, 'title', path) ?? '',
      url: url.startsWith('http://')
          ? url.replaceFirst('http://', 'https://')
          : url,
    );
  }

  final String id;
  final String title;
  final String url;
}

/// Đọc response của `/direct/site.json`.
///
/// Ném [FormatException] khi nội dung không phải JSON hoặc sai cấu trúc. Thông
/// báo chỉ nêu vị trí và kiểu dữ liệu, không chứa dữ liệu của người dùng.
List<Site> parseSiteCollection(String body) {
  final Object? json;
  try {
    json = jsonDecode(body);
  } on FormatException {
    // Không giữ lỗi gốc vì nó chứa nội dung response.
    throw const FormatException('Response is not valid JSON');
  }
  return _list(
    _object(json, r'$')['site_collection'],
    'site_collection',
    Site.fromJson,
  );
}

Map<String, dynamic> _object(Object? value, String path) =>
    value is Map<String, dynamic>
    ? value
    : throw FormatException(
        '$path: expected an object, got ${value.runtimeType}',
      );

List<T> _list<T>(
  Object? value,
  String path,
  T Function(Object? json, String path) fromJson,
) {
  if (value is! List) {
    throw FormatException('$path: expected an array, got ${value.runtimeType}');
  }
  return [
    for (final (index, item) in value.indexed) fromJson(item, '$path[$index]'),
  ];
}

String? _string(Map<String, dynamic> map, String key, String path) {
  final value = map[key];
  return value is String?
      ? value
      : throw FormatException(
          '$path.$key: expected a string, got ${value.runtimeType}',
        );
}

String _id(Map<String, dynamic> map, String path) {
  final id = _string(map, 'id', path);
  return id == null || id.isEmpty
      ? throw FormatException('$path.id: missing or empty')
      : id;
}
