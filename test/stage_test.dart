import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sophia/data/quote.dart';
import 'package:sophia/design/theme.dart';
import 'package:sophia/design/tokens.dart';
import 'package:sophia/features/today/quote_stage.dart';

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
  testWidgets('the reading surface shows the quote, the author and one action', (tester) async {
    var advanced = 0;
    var saved = false;
    await tester.pumpWidget(
      harness(
        QuoteStage(
          quote: const Quote(text: 'The unexamined life is not worth living.', author: 'Socrates'),
          saved: false,
          onNext: () => advanced++,
          onToggleSave: () => saved = true,
          entranceKey: const ValueKey('one'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('The unexamined life is not worth living.'), findsOneWidget);
    expect(find.text('— Socrates'), findsOneWidget);
    expect(find.text('new quote'), findsOneWidget);

    await tester.tap(find.text('new quote'));
    expect(advanced, 1);
    expect(saved, isFalse);
  });

  testWidgets('a long quote steps the type down instead of shrinking to fit', (tester) async {
    final long = List.filled(22, 'word').join(' ');
    final many = List.filled(90, 'word').join(' ');
    await tester.pumpWidget(
      harness(
        QuoteStage(
          quote: Quote(text: long, author: 'Someone'),
          saved: true,
          onNext: () {},
          onToggleSave: () {},
          entranceKey: const ValueKey('long'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(Type.quoteSize(long, available: 700), lessThan(Type.quoteSize('short', available: 700)));
    expect(Type.quoteSize(many, available: 700), lessThan(Type.quoteSize(long, available: 700)));
    expect(Type.quoteSize(many), lessThanOrEqualTo(Type.quoteSize(long)));
    expect(Type.quoteSize(long, available: 300), lessThan(Type.quoteSize(long)));
    expect(Type.quoteSize('short'), 27);
    expect(find.text(long), findsOneWidget);
  });
}