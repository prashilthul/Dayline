import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sophia/design/theme.dart';
import 'package:sophia/design/tokens.dart';
import 'package:sophia/features/onboarding/onboarding.dart';

Widget harness(Widget child) => SophiaTheme(
      colors: SophiaColors.light,
      isDark: false,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: Type.material(SophiaColors.light, Brightness.light),
        home: Material(child: child),
      ),
    );

void main() {
  testWidgets('the sentence is on screen from the first frame and it advances', (tester) async {
    await tester.pumpWidget(
      harness(
        Onboarding(hasKey: false, onConnect: (_) async {}, onSkip: () {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('one quote, when the day needs one.'), findsNothing);
    expect(find.text('quote,'), findsOneWidget);
    expect(find.text('needs'), findsOneWidget);
    expect(find.text('begin'), findsOneWidget);

    await tester.tap(find.text('begin'));
    await tester.pumpAndSettle();
    expect(find.text('random'), findsOneWidget);
    expect(find.text('opening.'), findsOneWidget);

    await tester.tap(find.text('continue'));
    await tester.pumpAndSettle();
    expect(find.text('key,'), findsOneWidget);
    expect(find.text('open sophia'), findsOneWidget);
  });

  testWidgets('the words arrive one at a time and settle fully visible', (tester) async {
    await tester.pumpWidget(
      harness(
        Onboarding(hasKey: false, onConnect: (_) async {}, onSkip: () {}),
      ),
    );
    await tester.pump(const Duration(milliseconds: 90));
    final early = tester.widgetList<Opacity>(
      find.descendant(of: find.byType(Wrap), matching: find.byType(Opacity)),
    ).map((o) => o.opacity).toList();
    expect(early.length, greaterThan(1));
    expect(early.last, lessThan(early.first));

    await tester.pumpAndSettle();
    final settled = tester.widgetList<Opacity>(
      find.descendant(of: find.byType(Wrap), matching: find.byType(Opacity)),
    ).map((o) => o.opacity).toList();
    expect(settled.every((o) => o == 1.0), isTrue);
  });

  testWidgets('reduced motion shows the sentence without animating', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: harness(
          Onboarding(hasKey: false, onConnect: (_) async {}, onSkip: () {}),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('one quote, when the day needs one.'), findsOneWidget);
  });

  testWidgets('fits a small phone, with the keyboard taking the bottom half', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      harness(Onboarding(hasKey: false, onConnect: (_) async {}, onSkip: () {})),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('begin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('continue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'a-key');
    tester.view.viewInsets = const FakeViewPadding(bottom: 640);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}