// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starjoy/main.dart';

void main() {
  testWidgets('StarJoy opens and switches primary sections', (tester) async {
    await tester.pumpWidget(const StarJoyApp());

    // The app title appears in both the app bar and the home content.
    expect(find.text('StarJoy 星樂派對'), findsWidgets);
    expect(find.text('把歡樂，連結在一起'), findsOneWidget);

    await tester.tap(find.text('派對').last);
    await tester.pumpAndSettle();
    expect(find.text('語音派對'), findsOneWidget);

    await tester.tap(find.text('熱門語音房'));
    await tester.pumpAndSettle();
    expect(find.text('尚未連接正式伺服器'), findsOneWidget);
    expect(find.textContaining('不會顯示假房間'), findsOneWidget);
    final createRoomButton = tester.widget<IconButton>(
      find.descendant(
        of: find.byTooltip('建立房間'),
        matching: find.byType(IconButton),
      ),
    );
    expect(createRoomButton.onPressed, isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('遊戲').last);
    await tester.pumpAndSettle();
    expect(find.text('派對遊戲'), findsOneWidget);
  });
}
