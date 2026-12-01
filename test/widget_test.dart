import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:horn_stopper/app.dart';

void main() {
  testWidgets('Horn Guard app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const HornGuardApp());
    await tester.pump();

    expect(find.byType(HornGuardApp), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Horn Guard'), findsOneWidget);
  });
}
