const _configuredBaseUrl = String.fromEnvironment(
  'BASE_URL',
  defaultValue: 'https://xmyworkspace.com',
);

/// Tạo URL API từ [baseUrl], hoặc từ build define `BASE_URL` nếu bỏ trống.
Uri createApiUri(String path, {String? baseUrl}) {
  final value = baseUrl ?? _configuredBaseUrl;
  final uri = Uri.parse(value);
  if ((uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    throw ArgumentError.value(
      value,
      'baseUrl',
      'Must be an HTTP(S) base URL without a query or fragment.',
    );
  }
  return uri.replace(path: path);
}
