// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starjoy/features/characters/chibi_mascot.dart';

void main() {
  testWidgets('renders the shared chibi character variants', (tester) async {
    for (final kind in ChibiKind.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChibiMascot(kind: kind, size: 96),
          ),
        ),
      );
      expect(find.byType(ChibiMascot), findsOneWidget);
      expect(tester.getSize(find.byType(ChibiMascot)).width, 96);
    }
  });
}
