import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dayline/design/components.dart';
import 'package:dayline/design/theme.dart';
import 'package:dayline/design/tokens.dart';
import 'package:dayline/features/onboarding/onboarding.dart';

Widget harness(Widget child) => DaylineTheme(
      colors: DaylineColors.light,
      isDark: false,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: Type.material(DaylineColors.light, Brightness.light),
        home: Material(child: child),
      ),
    );

Onboarding flow({bool hasKey = false}) =>
    Onboarding(hasKey: hasKey, onConnect: (_) async {}, onSkip: () {});

/// A 360 by 800 phone, which is what the swipe thresholds are tuned for.
Future<void> open(WidgetTester tester, {bool hasKey = false}) async {
  tester.view.physicalSize = const Size(720, 1600);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(harness(flow(hasKey: hasKey)));
  await tester.pumpAndSettle();
}

Future<void> swipe(WidgetTester tester, double dx) async {
  await tester.drag(find.byKey(const ValueKey('onboarding-pages')), Offset(dx, 0));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the first card is a sentence, and it has no button', (tester) async {
    await open(tester);
    expect(find.text('needs'), findsOneWidget);
    expect(find.byType(PrimaryButton), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('swiping left turns to the next card', (tester) async {
    await open(tester);
    await swipe(tester, -300);
    expect(find.text('random'), findsOneWidget);
    await swipe(tester, -300);
    expect(find.text('key,'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('swiping right goes back, and the last card stops there', (tester) async {
    await open(tester);
    await swipe(tester, -300);
    await swipe(tester, -300);
    await swipe(tester, -300);
    expect(find.byType(TextField), findsOneWidget);

    await swipe(tester, 300);
    expect(find.text('random'), findsOneWidget);
    await swipe(tester, 300);
    expect(find.text('needs'), findsOneWidget);

    await swipe(tester, 300);
    expect(find.text('needs'), findsOneWidget);
  });

  testWidgets('a short drag springs back to the same card', (tester) async {
    await open(tester);
    await swipe(tester, -40);
    expect(find.text('needs'), findsOneWidget);
  });

  testWidgets('the card follows the finger before it is committed', (tester) async {
    await open(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('onboarding-pages'))),
    );
    await gesture.moveBy(const Offset(-20, 0));
    await gesture.moveBy(const Offset(-180, 0));
    await tester.pump();
    // Both cards are on screen mid-drag: the next one is sliding in.
    expect(find.text('random'), findsOneWidget);
    expect(find.text('needs'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('random'), findsOneWidget);
    expect(find.text('needs'), findsNothing);
  });

  testWidgets('the words arrive one at a time and settle fully visible', (tester) async {
    // Deliberately not settled: the first frame of the reveal is the point.
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness(flow()));
    await tester.pump(const Duration(milliseconds: 3300));
    expect(tester.takeException(), isNull);
    final early = tester
        .widgetList<Opacity>(
          find.descendant(of: find.byType(Wrap), matching: find.byType(Opacity)),
        )
        .map((o) => o.opacity)
        .toList();
    expect(early.length, greaterThan(1));
    // Later words are still waiting their turn.
    expect(early.last, lessThan(early.first));
    await tester.pumpAndSettle();
    final settled = tester
        .widgetList<Opacity>(
          find.descendant(of: find.byType(Wrap), matching: find.byType(Opacity)),
        )
        .map((o) => o.opacity)
        .toList();
    expect(settled.every((o) => o == 1.0), isTrue);
  });

  testWidgets('reduced motion shows the sentence without animating', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: harness(flow()),
      ),
    );
    await tester.pump();
    expect(find.text('one quote, when the day needs one.'), findsOneWidget);
  });

  testWidgets('fits a small phone, with the keyboard taking the bottom half', (tester) async {
    await open(tester);
    await swipe(tester, -300);
    await swipe(tester, -300);
    tester.view.viewInsets = const FakeViewPadding(bottom: 620);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'a-key');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
