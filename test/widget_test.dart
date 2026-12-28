import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mws_app/auth_service.dart';
import 'package:mws_app/main.dart';

void main() {
  testWidgets('signs in with demo credentials, shows API code, and logs out', (
    tester,
  ) async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.toString(), 'https://xmyworkspace.com/direct/session');
      expect(request.bodyFields, {'_username': 'demo', '_password': 'demo'});
      return http.Response('demo-session-code', 201);
    });
    final authService = AuthService(client: client);
    await tester.pumpWidget(MyApp(authService: authService));

    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller
          ?.text,
      'demo',
    );
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).last)
          .controller
          ?.text,
      'demo',
    );

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Đăng nhập thành công'), findsOneWidget);
    expect(find.text('demo-session-code'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('demo')),
      findsOneWidget,
    );

    await tester.tap(find.text('Logout').last);
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets(
    'opens Home with the entered username when the backend rejects login',
    (tester) async {
      final authService = AuthService(
        client: MockClient(
          (_) async => http.Response('<html>invalid credentials</html>', 403),
        ),
      );
      await tester.pumpWidget(MyApp(authService: authService));

      await tester.enterText(find.byType(TextFormField).first, 'alice');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Đăng nhập giả lập thành công'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('alice')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'opens Home with a simulated session when the server is offline',
    (tester) async {
      final authService = AuthService(
        client: MockClient(
          (_) async => throw http.ClientException('Connection refused'),
        ),
      );
      await tester.pumpWidget(MyApp(authService: authService));

      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Đăng nhập giả lập thành công'), findsOneWidget);
      expect(find.text(AuthService.debugSimulatedSessionCode), findsOneWidget);
      expect(
        find.text('Đây là phiên đăng nhập giả lập, chỉ dùng trong debug mode.'),
        findsOneWidget,
      );
    },
  );

  test('uses the debug offline session after a request timeout', () async {
    final authService = AuthService(
      client: MockClient((_) async => throw TimeoutException('Timed out')),
    );
    addTearDown(authService.close);

    final sessionCode = await authService.signIn('demo', 'demo');

    expect(sessionCode, AuthService.debugSimulatedSessionCode);
  });
}
