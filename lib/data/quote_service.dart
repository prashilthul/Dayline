import 'dart:async';
import 'dart:math';

import 'quote.dart';
import 'quotes_api.dart';
import 'secrets.dart';
import 'settings.dart';
import 'store.dart';

/// Chooses what the reading surface shows and where it comes from.
///
/// Order of preference: a fresh API quote for the current slot, a quote from
/// the local history the reader has not seen since, then the shipped offline
/// set. A failure never blanks the screen; it only downgrades the source.
class QuoteService {
  QuoteService({
    required this.store,
    QuotesApi? api,
    Object? secrets,
    Random? random,
  })  :
        _api = api ?? QuotesApi(),
        _secrets = secrets ?? Secrets(),
        _random = random ?? Random();

  final DaylineStore store;
  final QuotesApi _api;
  final Object _secrets;
  final Random _random;

  ApiException? _lastFailure;
  ApiException? get lastFailure => _lastFailure;

  String? _topicFor(int slot) {
    final picked = store.settings.topics.toList()..sort();
    if (picked.isEmpty) return null;
    return picked[slot % picked.length];
  }

  Future<String?> _readKey() async {
    final reader = _secrets;
    if (reader is Secrets) return reader.readApiKey();
    if (reader is NoSecrets) return reader.readApiKey();
    return null;
  }

  /// Fetches the next quote. Never throws: the worst case is the offline set.
  Future<Quote> next({int slot = 0}) async {
    final key = await _readKey();
    if (key == null) {
      _lastFailure = const ApiException(ApiFailure.missingKey);
      return _fallback();
    }
    try {
      final quote = await _api.random(key: key, topic: _topicFor(slot));
      _lastFailure = null;
      return quote;
    } on ApiException catch (error) {
      _lastFailure = error;
    } catch (error) {
      _lastFailure = ApiException(ApiFailure.malformed, error.toString());
    }
    return _fallback();
  }

  /// Validates a key before it is stored, so a typo fails at the field and
  /// not later on an anonymous reading surface.
  Future<Quote> test(String key) async {
    final quote = await _api.random(key: key);
    _lastFailure = null;
    return quote;
  }

  Quote _fallback() {
    final currentId = store.current?.id;
    final unseen = offlineQuotes.where((quote) => quote.id != currentId).toList(growable: false);
    final pool = unseen.isEmpty ? offlineQuotes : unseen;
    return pool[_random.nextInt(pool.length)];
  }

  void dispose() => _api.close();
}

/// Owns the plan of when reminders fire, so the UI, the settings copy and the
/// scheduler all read the same times.
class ReminderSchedule {
  const ReminderSchedule(this.plan);

  final ReminderPlan plan;

  List<DateTime> next(DateTime from, {int days = 2}) {
    final times = <DateTime>[];
    final today = DateTime(from.year, from.month, from.day);
    for (var offset = 0; offset < days + 3; offset++) {
      final day = today.add(Duration(days: offset));
      for (final time in plan.timesFor(day)) {
        if (time.isAfter(from)) times.add(time);
      }
      if (times.length >= plan.perDay * days) break;
    }
    return times;
  }

  DateTime? nextAt(DateTime from) {
    final upcoming = next(from, days: 1);
    return upcoming.isEmpty ? null : upcoming.first;
  }

  /// How long the next reminder waits, in the reader's words.
  String untilNext(DateTime from) {
    final at = nextAt(from);
    if (at == null) return 'paused';
    final delta = at.difference(from);
    if (delta.inMinutes < 1) return 'within a minute';
    if (delta.inMinutes < 60) return 'in ${delta.inMinutes} min';
    final hours = delta.inHours;
    final minutes = delta.inMinutes % 60;
    if (minutes == 0) return 'in $hours h';
    return 'in $hours h $minutes m';
  }
}
