import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unifood/screens/welcome_screen.dart';

void main() {
  testWidgets('Maybe Later records completion once without needing location', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var continuations = 0;
    await tester.pumpWidget(
      MaterialApp(home: WelcomeScreen(onContinue: () => continuations++)),
    );
    await tester.tap(find.text('Maybe Later'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(welcomePreference), isTrue);
    expect(continuations, 1);
  });
}
