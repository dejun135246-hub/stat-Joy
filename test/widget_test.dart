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

    await tester.tap(find.text('遊戲').last);
    await tester.pumpAndSettle();
    expect(find.text('派對遊戲'), findsOneWidget);
  });
}
