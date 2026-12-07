// Renders the README screenshots into docs/screenshots. Not part of the test
// suite; run it on purpose:
//   flutter test tool/screenshots_test.dart --update-goldens
import 'dart:io';

import 'package:dayline/data/quote.dart';
import 'package:dayline/data/settings.dart';
import 'package:dayline/design/chrome.dart';
import 'package:dayline/design/key_field.dart';
import 'package:dayline/design/theme.dart';
import 'package:dayline/design/tokens.dart';
import 'package:dayline/features/onboarding/onboarding.dart';
import 'package:dayline/features/saved/saved_list.dart';
import 'package:dayline/features/settings/settings_screen.dart';
import 'package:dayline/features/today/quote_stage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const quotes = [
  Quote(text: 'We suffer more often in imagination than in reality.', author: 'Seneca', source: 'Letters from a Stoic'),
  Quote(text: 'The unexamined life is not worth living.', author: 'Socrates'),
  Quote(text: 'Waste no more time arguing what a good man should be. Be one.', author: 'Marcus Aurelius'),
];

Future<void> font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    loader.addFont(Future.value(ByteData.sublistView(File(file).readAsBytesSync())));
  }
  await loader.load();
}

Widget frame(Widget child, {bool dark = true}) {
  final k = dark ? DaylineColors.dark : DaylineColors.light;
  return DaylineTheme(
    colors: k,
    isDark: dark,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: Type.material(k, dark ? Brightness.dark : Brightness.light),
      home: RepaintBoundary(key: const ValueKey('shot'), child: Material(color: k.bg, child: child)),
    ),
  );
}

Widget app(DaylineTab tab, Widget body) => SafeArea(
      child: Column(
        children: [
          const DaylineBar(pill: 'next 14:20'),
          Expanded(child: body),
          DaylineNav(current: tab, onSelect: (_) {}, savedCount: quotes.length),
        ],
      ),
    );

Future<void> shoot(WidgetTester tester, String name) => expectLater(
      find.byKey(const ValueKey('shot')),
      matchesGoldenFile('../docs/screenshots/$name.png'),
    );

void main() {
  setUpAll(() async {
        await font('JetBrainsMono', ['assets/fonts/JetBrainsMono-Regular.ttf', 'assets/fonts/JetBrainsMono-Bold.ttf']);
    await font('MaterialIcons', ['${Platform.environment['HOME']}/Downloads/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  });

  setUp(() {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.platformDispatcher.views.first.physicalSize = const Size(1080, 2340);
    binding.platformDispatcher.views.first.devicePixelRatio = 3;
  });

  testWidgets('onboarding', (tester) async {
    await tester.pumpWidget(frame(Onboarding(hasKey: false, onConnect: (_) async {}, onSkip: () {})));
    await tester.pumpAndSettle();
    await shoot(tester, '1-onboarding-quote');
    for (final name in ['2-onboarding-reminders', '3-onboarding-key']) {
      await tester.drag(find.byKey(const ValueKey('onboarding-pages')), const Offset(-300, 0));
      await tester.pumpAndSettle();
      await shoot(tester, name);
    }
  });

  testWidgets('today', (tester) async {
    await tester.pumpWidget(frame(app(
      DaylineTab.today,
      QuoteStage(quote: quotes.first, saved: true, onNext: () {}, onToggleSave: () {}, entranceKey: const ValueKey(1)),
    )));
    await tester.pumpAndSettle();
    await shoot(tester, '4-today');
  });

  testWidgets('today, light', (tester) async {
    await tester.pumpWidget(frame(
      app(
        DaylineTab.today,
        QuoteStage(quote: quotes[2], saved: false, onNext: () {}, onToggleSave: () {}, entranceKey: const ValueKey(2)),
      ),
      dark: false,
    ));
    await tester.pumpAndSettle();
    await shoot(tester, '5-today-light');
  });

  testWidgets('saved', (tester) async {
    await tester.pumpWidget(frame(app(
      DaylineTab.saved,
      SavedList(quotes: quotes, onOpen: (_) {}, onRemove: (_) {}, onRestore: (_) {}),
    )));
    await tester.pumpAndSettle();
    await shoot(tester, '6-saved');
  });

  testWidgets('settings', (tester) async {
    await tester.pumpWidget(frame(app(
      DaylineTab.settings,
      SettingsScreen(
        settings: const DaylineSettings(),
        keyController: TextEditingController(text: '••••••••••••••••'),
        keyStatus: KeyStatus.stored,
        keyBusy: false,
        onSubmitKey: () {},
        onRemoveKey: () {},
        onScheme: (_) {},
        onToggleTopic: (_) {},
        onReminders: (_) {},
        onRequestReminders: () {},
        onWidgetToggle: (_) {},
        onClearSaved: () {},
        remindersEnabled: true,
        remindersGranted: true,
        scheduled: 3,
      ),
    )));
    await tester.pumpAndSettle();
    await shoot(tester, '7-settings');
  });
}
