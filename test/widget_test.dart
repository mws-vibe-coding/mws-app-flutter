import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mws_app/auth_service.dart';
import 'package:mws_app/main.dart';

void main() {
  testWidgets(
    'signs in, shows departments and tools, and logs out from the user menu',
    (tester) async {
      final client = MockClient((request) async {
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
      final authService = AuthService(
        client: client,
        baseUrl: 'https://auth.example.test',
      );
      await tester.pumpWidget(MyApp(authService: authService));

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

      expect(find.text('Danh sách Phòng ban'), findsOneWidget);
      expect(find.text('Phòng Công nghệ thông tin'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('demo')),
        findsOneWidget,
      );

      await tester.tap(find.text('Phòng Công nghệ thông tin'));
      await tester.pumpAndSettle();
      expect(find.text('Quản lý thiết bị'), findsOneWidget);
      expect(find.text('Hỗ trợ kỹ thuật'), findsOneWidget);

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
      final authService = AuthService(
        client: MockClient(
          (_) async => http.Response('<html>invalid credentials</html>', 403),
        ),
      );
      await tester.pumpWidget(MyApp(authService: authService));

      await tester.enterText(find.byType(TextFormField).first, 'alice');
      await tester.enterText(find.byType(TextFormField).last, 'wrong-password');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsOneWidget);
      expect(
        find.text('Username hoặc Password không đúng. Vui lòng kiểm tra lại.'),
        findsOneWidget,
      );
      expect(find.text('Danh sách Phòng ban'), findsNothing);
    },
  );

  testWidgets(
    'shows a connection error and remains on Login when the server is offline',
    (tester) async {
      final authService = AuthService(
        client: MockClient(
          (_) async => throw http.ClientException('Connection refused'),
        ),
      );
      await tester.pumpWidget(MyApp(authService: authService));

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
      expect(find.text('Danh sách Phòng ban'), findsNothing);
    },
  );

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
