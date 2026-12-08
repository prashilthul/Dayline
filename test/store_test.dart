import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dayline/data/quote.dart';
import 'package:dayline/data/settings.dart';
import 'package:dayline/data/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a quote, its place in history and its settings survive a reload', () async {
    final store = await DaylineStore.load(pushToWidget: false);
    const quote = Quote(text: 'the day is long', author: 'someone');

    await store.showQuote(quote);
    await store.toggleSaved(quote);
    store.updateSettings(
      store.settings.copyWith(scheme: SchemeChoice.dark, topics: {'truth'}),
    );

    final again = await DaylineStore.load(pushToWidget: false);
    expect(again.current?.text, 'the day is long');
    expect(again.saved, hasLength(1));
    expect(again.history.first.id, quote.id);
    expect(again.settings.scheme, SchemeChoice.dark);
    expect(again.settings.topics, {'truth'});
  });

  test('history keeps its newest forty and forgets the tail', () async {
    final store = await DaylineStore.load(pushToWidget: false);
    for (var i = 0; i < 45; i++) {
      await store.showQuote(Quote(text: 'quote $i', author: 'author'));
    }

    expect(store.history, hasLength(40));
    expect(store.history.first.text, 'quote 44');
    expect(store.history.last.text, 'quote 5');
  });
}
