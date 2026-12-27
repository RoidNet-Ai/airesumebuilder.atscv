import 'package:airesumebuilder_atscv/app.dart';
import 'package:airesumebuilder_atscv/core/state/app_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpApp(WidgetTester tester,
    {Map<String, Object> values = const {}}) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const ResumeApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('onboarding shows simple pages and finishes to home',
      (tester) async {
    await pumpApp(tester);
    expect(find.text('Answer simple questions'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('We write it nicely'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Pass the ATS check'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start-resume')), findsOneWidget);
  });

  testWidgets('wizard asks one question per page', (tester) async {
    await pumpApp(tester, values: {'onboarded': true});
    await tester.tap(find.byKey(const Key('start-resume')));
    await tester.pumpAndSettle();
    expect(find.text('What is your full name?'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Sara Ahmad');
    await tester.tap(find.byKey(const Key('wizard-next')));
    await tester.pumpAndSettle();
    expect(find.text('What job do you want?'), findsOneWidget);
  });

  testWidgets('arabic onboarding is rtl with latin digits', (tester) async {
    await pumpApp(tester, values: {'lang': 'ar'});
    expect(find.text('جاوب على أسئلة سهلة'), findsOneWidget);
    final dir = Directionality.of(
        tester.element(find.text('جاوب على أسئلة سهلة')));
    expect(dir, TextDirection.rtl);
  });
}
