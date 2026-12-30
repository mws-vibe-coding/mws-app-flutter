import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mws_app/auth_service.dart';
import 'package:mws_app/main.dart';
import 'package:mws_app/site_service.dart';

const _sessionId = '123e4567-e89b-12d3-a456-426614174000';
const _baseUrl = 'https://auth.example.test';

/// Dựng app với login luôn thành công; [onSites] trả lời `/direct/site.json`.
Future<void> _pumpAndSignIn(
  WidgetTester tester,
  Future<http.Response> Function(http.Request request) onSites,
) async {
  final client = MockClient(
    (request) async => request.url.path == '/direct/session'
        ? http.Response(_sessionId, 201)
        : onSites(request),
  );
  await tester.pumpWidget(_app(client));
  await tester.enterText(find.byType(TextFormField).first, 'demo');
  await tester.enterText(find.byType(TextFormField).last, 'demo');
  await tester.tap(find.text('Sign in'));
  await tester.pump();
  await tester.pump();
}

MyApp _app(http.Client client) => MyApp(
  authService: AuthService(client: client, baseUrl: _baseUrl),
  siteService: SiteService(client: client, baseUrl: _baseUrl),
);

http.Response _json(String body) => http.Response(
  body,
  200,
  headers: {'content-type': 'application/json;charset=UTF-8'},
);

void main() {
  testWidgets(
    'signs in, shows joined sites and tools, and logs out from the user menu',
    (tester) async {
      final client = MockClient((request) async {
        if (request.url.path == '/direct/site.json') {
          expect(request.method, 'GET');
          expect(request.url.hasQuery, isFalse);
          expect(request.headers['Cookie'], 'JSESSIONID=$_sessionId');
          return _json(
            '{"site_collection":[{"id":"s1","title":"Phòng Nhân Sự",'
            '"shortDescription":"Hồ sơ nhân viên","sitePages":'
            '[{"id":"p1","title":"Quản lý nhân sự","url":"#qlns"}]}]}',
          );
        }
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'https://auth.example.test/direct/session',
        );
        expect(
          request.headers['Content-Type'],
          'application/x-www-form-urlencoded',
        );
        expect(request.bodyFields, {'_username': 'demo', '_password': 'demo'});
        return http.Response('123e4567-e89b-12d3-a456-426614174000', 201);
      });
      await tester.pumpWidget(_app(client));

      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller
            ?.text,
        isEmpty,
      );
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).last)
            .controller
            ?.text,
        isEmpty,
      );

      await tester.enterText(find.byType(TextFormField).first, 'demo');
      await tester.enterText(find.byType(TextFormField).last, 'demo');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Sites đã tham gia'), findsOneWidget);
      expect(find.text('Phòng Nhân Sự'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('demo')),
        findsOneWidget,
      );

      await tester.tap(find.text('Phòng Nhân Sự'));
      await tester.pumpAndSettle();
      expect(find.text('Quản lý nhân sự'), findsOneWidget);
      expect(find.text('Hồ sơ nhân viên'), findsOneWidget);

      await tester.tap(find.byTooltip('Tài khoản demo'));
      await tester.pumpAndSettle();
      expect(find.text('Logout'), findsOneWidget);
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);
    },
  );

  testWidgets(
    'shows an error and remains on Login when the backend rejects login',
    (tester) async {
      final client = MockClient(
        (_) async => http.Response('<html>invalid credentials</html>', 403),
      );
      await tester.pumpWidget(_app(client));

      await tester.enterText(find.byType(TextFormField).first, 'alice');
      await tester.enterText(find.byType(TextFormField).last, 'wrong-password');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsOneWidget);
      expect(
        find.text('Username hoặc Password không đúng. Vui lòng kiểm tra lại.'),
        findsOneWidget,
      );
      expect(find.text('Sites đã tham gia'), findsNothing);
    },
  );

  testWidgets(
    'shows a connection error and remains on Login when the server is offline',
    (tester) async {
      final client = MockClient(
        (_) async => throw http.ClientException('Connection refused'),
      );
      await tester.pumpWidget(_app(client));

      await tester.enterText(find.byType(TextFormField).first, 'demo');
      await tester.enterText(find.byType(TextFormField).last, 'demo');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsOneWidget);
      expect(
        find.text(
          'Không thể kết nối đến máy chủ. Vui lòng kiểm tra Internet và thử lại.',
        ),
        findsOneWidget,
      );
      expect(find.text('Sites đã tham gia'), findsNothing);
    },
  );

  testWidgets('does not request sites before login', (tester) async {
    final client = MockClient((_) async => fail('Unexpected request'));
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('shows an empty state when no site was joined', (tester) async {
    await _pumpAndSignIn(
      tester,
      (_) async => _json('{"entityPrefix":"site","site_collection":[]}'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bạn chưa tham gia site nào.'), findsOneWidget);
  });

  testWidgets('shows an error, not an empty list, and can retry', (
    tester,
  ) async {
    var calls = 0;
    await _pumpAndSignIn(
      tester,
      (_) async => ++calls == 1
          ? http.Response('oops', 500)
          : _json('{"site_collection":[{"id":"s1","title":"Site A"}]}'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('HTTP 500'), findsOneWidget);
    expect(find.text('Bạn chưa tham gia site nào.'), findsNothing);

    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Site A'), findsOneWidget);
    expect(find.textContaining('HTTP 500'), findsNothing);
  });

  testWidgets('returns to Login when the session has expired', (tester) async {
    await _pumpAndSignIn(
      tester,
      (_) async => http.Response(
        '{"site_collection":[]}',
        200,
        headers: {'set-cookie': 'JSESSIONID=another-session.MWS1; Path=/'},
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng nhập lại'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('ignores sites that arrive after logout', (tester) async {
    final response = Completer<http.Response>();
    await _pumpAndSignIn(tester, (_) => response.future);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(find.byTooltip('Tài khoản demo'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    response.complete(
      _json('{"site_collection":[{"id":"s1","title":"Site A"}]}'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Site A'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('reports a request timeout instead of simulating a session', () async {
    final authService = AuthService(
      client: MockClient((_) async => throw TimeoutException('Timed out')),
    );
    addTearDown(authService.close);

    await expectLater(
      authService.signIn('demo', 'demo'),
      throwsA(isA<AuthException>()),
    );
  });

  test('accepts only HTTP 201 with a 36-character session code', () async {
    for (final response in [
      http.Response('123e4567-e89b-12d3-a456-426614174000', 200),
      http.Response('invalid-session-code', 201),
    ]) {
      final authService = AuthService(
        client: MockClient((_) async => response),
      );
      addTearDown(authService.close);

      await expectLater(
        authService.signIn('demo', 'demo'),
        throwsA(isA<AuthException>()),
      );
    }
  });
}
