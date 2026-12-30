import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:http/testing.dart';

import 'package:mws_app/auth_service.dart';
import 'package:mws_app/main.dart';
import 'package:mws_app/site.dart';
import 'package:mws_app/site_service.dart';

/// Bật để chạy thêm luồng đăng nhập trên máy chủ thật:
/// `flutter test test/demo_login_test.dart --dart-define=LIVE_TEST=true`
const _live = bool.fromEnvironment('LIVE_TEST');

/// Dữ liệu lấy từ Postman bằng tài khoản demo.
final _fixture = File('test/fixtures/demo_sites.json').readAsStringSync();

void main() {
  test('parses every site and page of the Postman data', () {
    final raw =
        (jsonDecode(_fixture) as Map<String, dynamic>)['site_collection']
            as List;
    final sites = parseSiteCollection(_fixture);

    expect(sites, hasLength(9));
    expect(sites.map(_toJson), [
      for (final site in raw)
        {
          'id': site['id'],
          'title': site['title'],
          'shortDescription': site['shortDescription'] ?? '',
          'description': site['description'] ?? '',
          'htmlDescription': site['htmlDescription'] ?? '',
          'contactName': site['contactName'] ?? '',
          'contactEmail': site['contactEmail'],
          'sitePages': [
            for (final page in site['sitePages'])
              {'id': page['id'], 'title': page['title'], 'url': page['url']},
          ],
        },
    ]);
  });

  testWidgets('demo signs in and sees every joined site (mock server)', (
    tester,
  ) async {
    await _signInAndCheckSites(
      tester,
      MockClient(
        (request) async => request.url.path == '/direct/session'
            ? http.Response('123e4567-e89b-12d3-a456-426614174000', 201)
            : http.Response.bytes(utf8.encode(_fixture), 200),
      ),
    );
  });

  testWidgets('demo signs in and sees every joined site (live server)', (
    tester,
  ) async {
    // Widget test mặc định chặn mạng; client này dùng mạng thật.
    final client = HttpOverrides.runWithHttpOverrides(
      () => IOClient(HttpClient()),
      _RealNetwork(),
    );
    await _signInAndCheckSites(tester, client);
  }, skip: !_live);
}

class _RealNetwork extends HttpOverrides {}

Future<void> _signInAndCheckSites(
  WidgetTester tester,
  http.Client client,
) async {
  final service = _RecordingSiteService(client);
  await tester.pumpWidget(
    MyApp(
      authService: AuthService(client: client),
      siteService: service,
    ),
  );
  await tester.enterText(find.byType(TextFormField).first, 'demo');
  await tester.enterText(find.byType(TextFormField).last, 'demo');

  // runAsync cho phép request thật hoàn tất trong widget test.
  await tester.runAsync(() async {
    await tester.tap(find.text('Sign in'));
    final deadline = DateTime.now().add(const Duration(seconds: 35));
    while (service.sites == null && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await tester.pump();
    }
  });
  await tester.pumpAndSettle();

  final expected = parseSiteCollection(_fixture);
  expect(service.sites?.map(_toJson), expected.map(_toJson));
  expect(find.text('Sites đã tham gia'), findsOneWidget);

  for (final site in expected) {
    final card = find.byKey(ValueKey(site.id));
    Finder inCard(String text) =>
        find.descendant(of: card, matching: find.text(text));

    await tester.scrollUntilVisible(
      card,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    expect(inCard('${site.pages.length} công cụ'), findsOneWidget);
    if (site.shortDescription.isNotEmpty) {
      expect(inCard(site.shortDescription), findsOneWidget);
    }

    await tester.tap(inCard(site.title).first);
    await tester.pumpAndSettle();
    for (final page in site.pages) {
      expect(inCard(page.title), findsOneWidget);
    }
    await tester.tap(inCard(site.title).first);
    await tester.pumpAndSettle();
  }
}

class _RecordingSiteService extends SiteService {
  _RecordingSiteService(http.Client client) : super(client: client);

  List<Site>? sites;

  @override
  Future<List<Site>> fetchJoinedSites(String sessionId) async =>
      sites = await super.fetchJoinedSites(sessionId);
}

Map<String, Object?> _toJson(Site site) => {
  'id': site.id,
  'title': site.title,
  'shortDescription': site.shortDescription,
  'description': site.description,
  'htmlDescription': site.htmlDescription,
  'contactName': site.contactName,
  'contactEmail': site.contactEmail,
  'sitePages': [
    for (final page in site.pages)
      {'id': page.id, 'title': page.title, 'url': page.url},
  ],
};
