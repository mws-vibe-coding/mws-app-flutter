import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mws_app/site.dart';
import 'package:mws_app/site_service.dart';

const _sessionId = '123e4567-e89b-12d3-a456-426614174000';

Future<List<Site>> _fetch(FutureOr<http.Response> Function() respond) =>
    SiteService(
      client: MockClient((_) async => respond()),
      baseUrl: 'https://api.example.test',
    ).fetchJoinedSites(_sessionId);

void main() {
  test('parses all fields and upgrades page URLs to https', () {
    final site = parseSiteCollection('''
      {"site_collection": [{
        "id": "s1", "title": "T", "shortDescription": "S",
        "description": "D", "htmlDescription": "<p>D</p>",
        "contactName": "N", "contactEmail": "n@example.test",
        "sitePages": [
          {"id": "p1", "title": "P", "url": "http://example.test/p"},
          {"id": "p2", "title": "Q", "url": "#q"}
        ]
      }]}''').single;

    expect(
      [site.id, site.title, site.shortDescription, site.description],
      ['s1', 'T', 'S', 'D'],
    );
    expect(
      [site.htmlDescription, site.contactName, site.contactEmail],
      ['<p>D</p>', 'N', 'n@example.test'],
    );
    expect(site.pages.map((page) => page.url), [
      'https://example.test/p',
      '#q',
    ]);
  });

  test('applies defaults for null and missing fields', () {
    final sites = parseSiteCollection(
      '{"site_collection":[{"id":"s1"},'
      '{"id":"s2","title":null,"sitePages":null}]}',
    );
    for (final site in sites) {
      expect(site.title, '');
      expect(site.shortDescription, '');
      expect(site.contactEmail, isNull);
      expect(site.pages, isEmpty);
    }
  });

  for (final body in [
    '<html>login</html>',
    '[]',
    '{}',
    '{"site_collection":null}',
    '{"site_collection":{}}',
    '{"site_collection":["x"]}',
    '{"site_collection":[{"title":"no id"}]}',
    '{"site_collection":[{"id":"s1","title":5}]}',
    '{"site_collection":[{"id":"s1","sitePages":{}}]}',
    '{"site_collection":[{"id":"s1","sitePages":[{"title":"no id"}]}]}',
  ]) {
    test('rejects malformed response $body', () async {
      expect(() => parseSiteCollection(body), throwsFormatException);
      await expectLater(
        _fetch(() => http.Response(body, 200)),
        throwsA(isA<SiteException>()),
      );
    });
  }

  test('reports HTTP, connection and timeout failures', () async {
    for (final respond in <http.Response Function()>[
      () => http.Response('{"site_collection":[]}', 503),
      () => throw http.ClientException('refused'),
      () => throw TimeoutException('slow'),
    ]) {
      await expectLater(_fetch(respond), throwsA(isA<SiteException>()));
    }
  });

  test('detects a replaced session but accepts a re-issued cookie', () async {
    http.Response respond(String session) => http.Response(
      '{"site_collection":[]}',
      200,
      headers: {
        'set-cookie':
            'a=b; Expires=Wed, 30 Dec 2026 07:41:10 GMT,'
            'JSESSIONID=$session.MWS1; Path=/; Secure; HttpOnly',
      },
    );
    await expectLater(
      _fetch(() => respond('00000000-0000-4000-8000-000000000000')),
      throwsA(isA<SessionExpiredException>()),
    );
    expect(await _fetch(() => respond(_sessionId)), isEmpty);
  });
}
