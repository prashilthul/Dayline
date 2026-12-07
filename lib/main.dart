import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/quote_service.dart';
import 'data/secrets.dart';
import 'data/settings.dart';
import 'data/store.dart';
import 'design/tokens.dart';
import 'features/notifications/reminder_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Desktop builds are a layout and motion preview; the phone owns the
  // widget and the keyring, and neither exists on a bare Linux window.
  final preview = !kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS);
  final store = await DaylineStore.load(pushToWidget: !preview);
  final service = QuoteService(store: store, secrets: preview ? NoSecrets() : null);
  final reminders = ReminderService();
  if (!preview) unawaited(reminders.ensureReady());

  // Draw behind both system bars so the paper runs to the edges; the app
  // repaints the bars to match the theme through an AnnotatedRegion.
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  final k = _initialColors(store.settings);
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: k.bg,
      statusBarIconBrightness: k.bg.computeLuminance() > 0.5 ? Brightness.dark : Brightness.light,
    ),
  );

  runApp(DaylineApp(store: store, service: service, reminders: reminders));
}

DaylineColors _initialColors(DaylineSettings settings) => switch (settings.scheme) {
      SchemeChoice.dark => DaylineColors.dark,
      _ => DaylineColors.light,
    };
