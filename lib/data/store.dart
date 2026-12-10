import 'dart:convert';

import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';

import 'package:home_widget/home_widget.dart';

import '../design/tokens.dart';
import 'prefs.dart';
import 'quote.dart';
import 'settings.dart';

/// The single source of truth for the session. Widgets listen, nothing else
/// mutates state: every write goes through here so the cache, the home-screen
/// widget and the UI can never disagree.
class DaylineStore extends ChangeNotifier {
  DaylineStore._(this._prefs, this._pushToWidget);

  static const int _historyLimit = 40;

  final Prefs _prefs;
  final bool _pushToWidget;

  DaylineSettings _settings = const DaylineSettings();
  Quote? _current;
  final List<Quote> _history = <Quote>[];
  List<Quote> _saved = const <Quote>[];
  bool _onboarded = false;
  bool _hasKey = false;

  static Future<DaylineStore> load({bool pushToWidget = true}) async {
    final store = DaylineStore._(await Prefs.load(), pushToWidget);
    store._restore();
    return store;
  }

  DaylineSettings get settings => _settings;
  Quote? get current => _current;
  List<Quote> get history => List.unmodifiable(_history);
  List<Quote> get saved => _saved;
  bool get onboarded => _onboarded;
  bool get hasKey => _hasKey;

  bool isSaved(Quote quote) => _saved.any((entry) => entry.id == quote.id);

  void _restore() {
    _settings = DaylineSettings.decode(_prefs.read(Prefs.topics));
    _onboarded = _prefs.read(Prefs.onboarding) == 'done';
    _current = _readQuote(_prefs.read(Prefs.current));
    _history
      ..clear()
      ..addAll(_readQuotes(_prefs.read(Prefs.seen)));
    _saved = _readQuotes(_prefs.read(Prefs.saved));
    if (_current != null &&
        !_history.any((entry) => entry.id == _current!.id)) {
      _history.insert(0, _current!);
    }
  }

  Quote? _readQuote(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return Quote.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  List<Quote> _readQuotes(String? raw) {
    if (raw == null || raw.isEmpty) return <Quote>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Quote>[];
      return [for (final item in decoded) ?Quote.fromJson(item)];
    } on FormatException {
      return <Quote>[];
    }
  }

  void setOnboarded(bool value) {
    _onboarded = value;
    _prefs.write(Prefs.onboarding, value ? 'done' : 'fresh');
    notifyListeners();
  }

  void setHasKey(bool value) {
    if (_hasKey == value) return;
    _hasKey = value;
    notifyListeners();
  }

  void updateSettings(DaylineSettings next) {
    _settings = next;
    _prefs.write(Prefs.topics, next.encode());
    notifyListeners();
  }

  /// Shows a quote on the reading surface, keeps it in the widget, and
  /// remembers it in the local history used for the offline rotation.
  Future<void> showQuote(Quote quote) async {
    _current = quote;
    _history
      ..removeWhere((entry) => entry.id == quote.id)
      ..insert(0, quote);
    if (_history.length > _historyLimit) {
      _history.removeRange(_historyLimit, _history.length);
    }
    await _prefs.write(Prefs.current, jsonEncode(quote.toJson()));
    await _prefs.write(
      Prefs.seen,
      jsonEncode([for (final entry in _history) entry.toJson()]),
    );
    notifyListeners();
    await _pushWidget(quote);
  }

  Future<void> toggleSaved(Quote quote) async {
    if (isSaved(quote)) {
      _saved = _saved
          .where((entry) => entry.id != quote.id)
          .toList(growable: false);
    } else {
      _saved = [quote, ..._saved];
    }
    await _prefs.write(
      Prefs.saved,
      jsonEncode([for (final entry in _saved) entry.toJson()]),
    );
    notifyListeners();
  }

  Future<void> removeSaved(Quote quote) => toggleSaved(quote);

  /// The widget follows the app's own light or dark, not the system's, so a
  /// forced theme stays forced after a restart.
  DaylineColors? _widgetColors;

  Future<void> setWidgetTheme(DaylineColors colors) async {
    if (_widgetColors == colors) return;
    _widgetColors = colors;
    // The empty card is drawn from the palette too, so the colours are pushed
    // whether or not there is a quote to ride with them.
    final quote = _current;
    await _pushWidgetTheme();
    if (quote != null) await _pushWidget(quote);
  }

  Future<void> _pushWidgetTheme() async {
    // The widget reads the palette from here, so an app with nothing read yet
    // still publishes it: the empty card is drawn in the same colours.
    if (!_pushToWidget) return;
    final colors = _widgetColors;
    if (colors == null) return;
    String hex(Color color) =>
        '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    // The widget writes its background as an opaque colour, and a launcher
    // that blends it would otherwise let a translucent surface through.
    final bg = Color(colors.bg.toARGB32() | 0xFF000000);
    try {
      await HomeWidget.saveWidgetData<String>('widget_bg', hex(bg));
      await HomeWidget.saveWidgetData<String>('widget_ink', hex(colors.ink));
      await HomeWidget.saveWidgetData<String>('widget_dim', hex(colors.ink3));
      await HomeWidget.saveWidgetData<String>('widget_accent', hex(colors.accent));
      await HomeWidget.saveWidgetData<String>('widget_live', hex(colors.live));
    } catch (error) {
      debugPrint('widget theme skipped: $error');
    }
  }

  /// Mirrors the quote into the home-screen widget's own preference file.
  Future<void> _pushWidget(Quote quote) async {
    if (!_pushToWidget) return;
    try {
      await HomeWidget.saveWidgetData<String>('quote_text', quote.text);
      await HomeWidget.saveWidgetData<String>('quote_author', quote.author);
      await HomeWidget.saveWidgetData<String>(
        'quote_source',
        quote.source ?? '',
      );
      await HomeWidget.saveWidgetData<String>('quote_id', quote.id);
      await HomeWidget.saveWidgetData<bool>(
        'quote_author_visible',
        _settings.widget.showAuthor,
      );
      // What the widget's own button may walk through without opening the app:
      // what was read, then the shipped set for variety.
      final pool = <String, Map<String, Object?>>{};
      for (final entry in [..._history, ...offlineQuotes]) {
        if (pool.length >= 24) break;
        pool.putIfAbsent(entry.id, () => {...entry.toJson(), 'id': entry.id});
      }
      await HomeWidget.saveWidgetData<String>(
        'widget_pool',
        jsonEncode(pool.values.toList()),
      );
      await _pushWidgetTheme();
      await _redrawWidget();
    } catch (error) {
      // The widget is a bonus surface; a missing platform must not break reads.
      debugPrint('widget update skipped: $error');
    }
  }

  Future<void> _redrawWidget() async {
    try {
      await HomeWidget.updateWidget(androidName: 'DaylineWidgetProvider');
    } catch (error) {
      debugPrint('widget redraw skipped: $error');
    }
  }

  /// The quote the home widget last showed, when it is not the one in memory.
  /// The widget can step through the pool by itself, so the app catches up
  /// when it comes back to the front.
  Future<Quote?> quoteFromWidget() async {
    if (!_pushToWidget) return null;
    try {
      final id = await HomeWidget.getWidgetData<String>('quote_id');
      if (id == null || id == _current?.id) return null;
      for (final quote in [..._history, ...offlineQuotes]) {
        if (quote.id == id) return quote;
      }
      return null;
    } catch (error) {
      debugPrint('widget sync skipped: $error');
      return null;
    }
  }

  Future<void> refreshWidget() async {
    final quote = _current;
    if (quote == null) {
      // No quote yet: redraw so the empty card picks up the current palette.
      await _pushWidgetTheme();
      await _redrawWidget();
      return;
    }
    await _pushWidget(quote);
  }
}
