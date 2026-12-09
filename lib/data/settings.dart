import 'dart:convert';
import 'dart:math';

import 'quote.dart';

enum SchemeChoice { system, light, dark }

/// Reminder plan. Every day the app rolls [perDay] random times inside
/// [startHour, endHour]. The roll is deterministic per local date, so a
/// restart never reshuffles the day.
class ReminderPlan {
  const ReminderPlan({
    this.enabled = true,
    this.perDay = 3,
    this.startHour = 8,
    this.endHour = 22,
    this.random = true,
  });

  /// Off is its own flag: turning reminders off keeps the cadence the reader
  /// chose, so turning them back on does not reset it.
  final bool enabled;
  final int perDay;
  final int startHour;
  final int endHour;
  final bool random;

  static const int minPerDay = 1;
  static const int maxPerDay = 6;

  /// Hours stay inside the day and the window never closes on itself.
  ReminderPlan copyWith({bool? enabled, int? perDay, int? startHour, int? endHour, bool? random}) {
    var start = (startHour ?? this.startHour).clamp(0, 23);
    var end = (endHour ?? this.endHour).clamp(1, 24);
    // The hour being moved pushes the other one along instead of crossing it.
    if (start >= end) endHour != null ? start = end - 1 : end = start + 1;
    return ReminderPlan(
      enabled: enabled ?? this.enabled,
      perDay: (perDay ?? this.perDay).clamp(minPerDay, maxPerDay),
      startHour: start,
      endHour: end,
      random: random ?? this.random,
    );
  }

  /// Ordered, de-duplicated minutes since midnight for a given local day.
  List<DateTime> timesFor(DateTime day) {
    if (!enabled) return const [];
    final rand = Random(_seed(day));
    final from = startHour * 60;
    final to = endHour * 60;
    final span = (to - from).clamp(1, 24 * 60);
    final picked = <int>{};
    var guard = 0;
    while (picked.length < perDay && guard < perDay * 40) {
      guard++;
      final minute = random ? from + rand.nextInt(span) : from + (span * picked.length) ~/ perDay;
      picked.add(minute.clamp(from, to - 1));
    }
    final sorted = picked.toList()..sort();
    return [
      for (final minute in sorted)
        DateTime(day.year, day.month, day.day, minute ~/ 60, minute % 60),
    ];
  }

  int _seed(DateTime day) => day.year * 10000 + day.month * 100 + day.day;

  Map<String, Object?> toJson() => {
        'enabled': enabled,
        'perDay': perDay,
        'startHour': startHour,
        'endHour': endHour,
        'random': random,
      };

  static ReminderPlan fromJson(Object? raw) {
    if (raw is! Map) return const ReminderPlan();
    int pick(String key, int fallback) {
      final value = raw[key];
      return value is int ? value : fallback;
    }

    final stored = pick('perDay', 3);
    // Plans written before `enabled` existed used zero for off.
    final enabled = raw['enabled'] is bool
        ? raw['enabled'] as bool
        : stored > 0;
    return ReminderPlan(
      enabled: enabled,
      perDay: stored.clamp(minPerDay, maxPerDay),
      startHour: pick('startHour', 8).clamp(0, 23),
      endHour: pick('endHour', 22).clamp(1, 24),
      random: raw['random'] is bool ? raw['random'] as bool : true,
    );
  }
}

class WidgetSettings {
  const WidgetSettings({this.showAuthor = true});

  /// Show the author under the quote on the home screen.
  final bool showAuthor;

  WidgetSettings copyWith({bool? showAuthor}) =>
      WidgetSettings(showAuthor: showAuthor ?? this.showAuthor);

  Map<String, Object?> toJson() => {'showAuthor': showAuthor};

  static WidgetSettings fromJson(Object? raw) {
    if (raw is! Map) return const WidgetSettings();
    return WidgetSettings(
      showAuthor: raw['showAuthor'] is bool ? raw['showAuthor'] as bool : true,
    );
  }
}
class DaylineSettings {
  const DaylineSettings({
    this.scheme = SchemeChoice.system,
    this.topics = const {'wisdom', 'philosophy', 'life'},
    this.reminders = const ReminderPlan(),
    this.widget = const WidgetSettings(),
  });

  final SchemeChoice scheme;
  final Set<String> topics;
  final ReminderPlan reminders;
  final WidgetSettings widget;

  DaylineSettings copyWith({
    SchemeChoice? scheme,
    Set<String>? topics,
    ReminderPlan? reminders,
    WidgetSettings? widget,
  }) =>
      DaylineSettings(
        scheme: scheme ?? this.scheme,
        topics: topics ?? this.topics,
        reminders: reminders ?? this.reminders,
        widget: widget ?? this.widget,
      );

  Map<String, Object?> toJson() => {
        'scheme': scheme.name,
        'topics': topics.toList(),
        'reminders': reminders.toJson(),
        'widget': widget.toJson(),
      };

  static DaylineSettings fromJson(Map<String, dynamic> json) {
    final topics = json['topics'];
    final schemeName = json['scheme'];
    return DaylineSettings(
      scheme: SchemeChoice.values.firstWhere(
        (value) => value.name == schemeName,
        orElse: () => SchemeChoice.system,
      ),
      topics: topics is List
          ? {
              for (final topic in topics)
                if (topic is String && daylineTopics.contains(topic)) topic,
            }
          : const {'wisdom', 'philosophy', 'life'},
      reminders: ReminderPlan.fromJson(json['reminders']),
      widget: WidgetSettings.fromJson(json['widget']),
    );
  }

  static DaylineSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return const DaylineSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return fromJson(decoded);
      if (decoded is Map) return fromJson(Map<String, dynamic>.from(decoded));
    } on FormatException {
      // A corrupt blob is treated as a fresh install rather than a crash.
    }
    return const DaylineSettings();
  }

  String encode() => jsonEncode(toJson());
}