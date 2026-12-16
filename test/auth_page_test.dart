// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starjoy/features/auth/auth_page.dart';

void main() {
  testWidgets('auth actions stay disabled until a backend is configured', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: AuthPage(authService: null)),
    );

    expect(find.text('登入服務尚未部署，因此目前不能建立或登入真實帳號。'
        '待後端 HTTPS 網址設定完成後，這裡就能連線使用。'), findsOneWidget);
    final loginButton = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(loginButton.onPressed, isNull);

    await tester.tap(find.text('還沒有帳號？立即註冊'));
    await tester.pumpAndSettle();

    expect(find.text('建立 StarJoy 帳號'), findsOneWidget);
    expect(find.text('玩家暱稱'), findsOneWidget);
    final registerButton = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(registerButton.onPressed, isNull);
  });
}
