import 'package:flutter_test/flutter_test.dart';

import 'package:unifood/main.dart';

void main() {
  testWidgets('UniFoodApp builds smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const UniFoodApp());
    await tester.pump();

    expect(find.byType(UniFoodApp), findsOneWidget);
  });
}