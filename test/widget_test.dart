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

    await tester.tap(find.text('Logout').last);
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('shows a friendly message when credentials are rejected', (
    tester,
  ) async {
    final authService = AuthService(
      client: MockClient(
        (_) async => http.Response('<html>invalid credentials</html>', 403),
      ),
    );
    await tester.pumpWidget(MyApp(authService: authService));

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Username hoặc Password không đúng. Hãy thử tài khoản demo/demo.',
      ),
      findsOneWidget,
    );
    expect(find.text('Sign in'), findsOneWidget);
  });
}
