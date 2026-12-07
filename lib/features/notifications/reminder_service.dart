import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../data/quote.dart';
import '../../data/settings.dart';

/// Local reminders. Three random times a day by default, each one carrying a
/// quote so the notification itself is worth opening.
///
/// Scheduling is idempotent: every call cancels the previous window first, so
/// changing a setting never leaves an orphaned notification behind.
class ReminderService {
  ReminderService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'dayline.reminders';
  static const String channelName = 'Dayline reminders';

  /// Every scheduled id is < this, so a cancel-and-reschedule never touches
  /// anything the app did not create.
  static const int idFloor = 4100;
  static const int horizonDays = 5;

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  Future<bool> ensureReady() async {
    if (_ready) return true;
    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name.identifier));
    } catch (error) {
      debugPrint('timezone lookup failed, staying on UTC: $error');
    }
    final initialized = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = initialized ?? false;
    return _ready;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<bool> requestPermission() async {
    await ensureReady();
    final android = _android;
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    return granted ?? false;
  }

  Future<bool> hasPermission() async {
    await ensureReady();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  /// Cancels and re-creates the window. Returns how many reminders are now
  /// scheduled, which is what the settings screen reports.
  Future<int> apply(ReminderPlan plan, {required bool enabled, DateTime? now}) async {
    await ensureReady();
    await cancelAll();
    if (!enabled) return 0;
    if (!await hasPermission()) return 0;

    final from = now ?? DateTime.now();
    final times = _window(plan, from);
    var id = idFloor;
    for (final time in times) {
      await _plugin.zonedSchedule(
        id: id++,
        title: _title(time),
        body: _body(id),
        scheduledDate: tz.TZDateTime.from(time, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: 'A quote, at a random time of day.',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            styleInformation: BigTextStyleInformation(''),
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    return times.length;
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  List<DateTime> _window(ReminderPlan plan, DateTime from) {
    final horizon = from.add(const Duration(days: horizonDays));
    final times = <DateTime>[];
    final today = DateTime(from.year, from.month, from.day);
    for (var offset = 0; offset <= horizonDays + 1; offset++) {
      for (final time in plan.timesFor(today.add(Duration(days: offset)))) {
        if (time.isAfter(from) && time.isBefore(horizon)) times.add(time);
      }
    }
    return times;
  }

  /// The reminder text is a quote, so a notification is never a bare nudge.
  String _title(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return 'dayline · $hour:$minute';
  }

  String _body(int seed) {
    final pool = offlineQuotes;
    final quote = pool[Random(seed).nextInt(pool.length)];
    return '${quote.text}\n\n${quote.attribution}';
  }
}

/// Remembers the last quote shown per local day, so the Android widget can
/// rotate without waking Flutter.
class WidgetMirror {
  static const String _key = 'dayline.widget.queue.v1';

  static Future<void> write(List<Quote> quotes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, quotes.map((quote) => '${quote.text}\u0001${quote.author}').join('\u0002'));
  }
}