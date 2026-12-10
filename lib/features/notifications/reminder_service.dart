import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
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

  /// Fourteen days is far enough that a reader who does not open the app for
  /// a fortnight still gets reminded, and small enough to reschedule quickly.
  static const int horizonDays = 14;

  final FlutterLocalNotificationsPlugin _plugin;
  Future<bool>? _starting;
  bool _ready = false;
  Quote? _pendingTap;

  /// Called while the app is alive when a reminder is tapped. The shell uses
  /// it to land on the quote the reminder announced.
  void Function(Quote quote)? onQuoteTapped;

  Future<bool> ensureReady() => _starting ??= _start();

  Future<bool> _start() async {
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (error) {
      debugPrint('timezone lookup failed, staying on UTC: $error');
    }
    final initialized = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) => _remember(response.payload),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      // Held for the boot path rather than announced, so the shell shows it
      // once instead of racing its own startup.
      _remember(launch?.notificationResponse?.payload, announce: false);
    }
    _ready = initialized ?? false;
    return _ready;
  }

  /// The quote a tapped reminder carried, held until the shell can show it.
  Quote? takePendingQuote() {
    final quote = _pendingTap;
    _pendingTap = null;
    return quote;
  }

  void _remember(String? payload, {bool announce = true}) {
    final quote = _quoteFrom(payload);
    if (quote == null) return;
    _pendingTap = quote;
    if (announce) onQuoteTapped?.call(quote);
  }

  Quote? _quoteFrom(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      return Quote.fromJson(jsonDecode(payload));
    } on FormatException {
      return null;
    }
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

  /// The reminders that fit in the current window, in order. A window starts
  /// at the beginning of the local day so a late-night open still schedules
  /// the next morning.
  static List<DateTime> windowFor(ReminderPlan plan, DateTime from) {
    final start = DateTime(from.year, from.month, from.day);
    final horizon = start.add(const Duration(days: horizonDays));
    final times = <DateTime>[];
    for (var offset = 0; offset < horizonDays; offset++) {
      for (final time in plan.timesFor(start.add(Duration(days: offset)))) {
        if (time.isAfter(from) && time.isBefore(horizon)) times.add(time);
      }
    }
    return times;
  }

  /// Cancels and re-creates the window. Returns how many reminders are now
  /// scheduled, which is what the settings screen reports.
  Future<int> apply(ReminderPlan plan, {required bool enabled, DateTime? now}) async {
    await ensureReady();
    await cancelAll();
    if (!enabled || !plan.enabled) return 0;
    if (!await hasPermission()) return 0;

    final times = windowFor(plan, now ?? DateTime.now());
    for (var index = 0; index < times.length; index++) {
      final time = times[index];
      final quote = _quoteFor(idFloor + index);
      final body = '${quote.text}\n\n${quote.attribution}';
      await _plugin.zonedSchedule(
        id: idFloor + index,
        title: _title(time),
        body: body,
        payload: jsonEncode(quote.toJson()),
        scheduledDate: tz.TZDateTime.from(time, tz.local),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: 'A quote, at a random time of day.',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            styleInformation: BigTextStyleInformation(body),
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

  /// The reminder text is a quote, so a notification is never a bare nudge.
  /// The hour comes from the rolled local time, which is the clock the reader
  /// reads even if the timezone lookup failed and scheduling fell back to UTC.
  String _title(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return 'dayline \u00b7 $hour:$minute';
  }

  Quote _quoteFor(int seed) {
    final pool = offlineQuotes;
    return pool[Random(seed).nextInt(pool.length)];
  }
}
