import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/quote.dart';
import 'data/quote_service.dart';
import 'data/quotes_api.dart';
import 'data/secrets.dart';
import 'data/settings.dart';
import 'data/store.dart';
import 'design/chrome.dart';
import 'design/key_field.dart';
import 'design/theme.dart';
import 'design/tokens.dart';
import 'features/notifications/reminder_service.dart';
import 'features/onboarding/onboarding.dart';
import 'features/saved/saved_list.dart';
import 'features/settings/settings_screen.dart';
import 'features/today/quote_stage.dart';

/// The only stateful composition. Data lives in [DaylineStore]; this shell
/// decides which unit is on screen and forwards intent.
class DaylineApp extends StatefulWidget {
  const DaylineApp({
    super.key,
    required this.store,
    required this.service,
    required this.reminders,
  });

  final DaylineStore store;
  final QuoteService service;
  final ReminderService reminders;

  @override
  State<DaylineApp> createState() => _DaylineAppState();
}

class _DaylineAppState extends State<DaylineApp> with WidgetsBindingObserver {
  final Secrets _secrets = Secrets();
  final TextEditingController _keyController = TextEditingController();

  DaylineTab _tab = DaylineTab.today;
  bool _booted = false;
  bool _busy = false;
  KeyStatus _keyStatus = KeyStatus.empty;
  String _entrance = 'boot';
  bool _remindersGranted = false;
  int _scheduled = 0;
  int _slot = 0;
  DateTime? _reminderSyncDay;

  DaylineStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_onStore);
    widget.reminders.onQuoteTapped = (quote) {
      if (store.onboarded) unawaited(_show(quote));
    };
    unawaited(_boot());
  }

  /// The widget draws itself on the launcher, so the plate only lifts once the
  /// app has gone and the home animation has finished; the native side holds
  /// the delay.
  static const MethodChannel _widget = MethodChannel('com.prash.dayline/widget');

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_resume());
    if (state == AppLifecycleState.paused) unawaited(_revealWidget());
  }

  /// Coming back to the app is the only reliable moment to notice that
  /// notification permission changed, and the window is topped up once a
  /// day so a fortnight away from the app still has reminders queued.
  Future<void> _resume() async {
    await _adoptWidgetQuote();
    final granted = await widget.reminders.hasPermission();
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    if (granted != _remindersGranted) {
      if (mounted) setState(() => _remindersGranted = granted);
      await _syncReminders();
      return;
    }
    if (!granted || _reminderSyncDay == day) return;
    _reminderSyncDay = day;
    await _syncReminders();
  }

  Future<void> _revealWidget() async {
    try {
      await _widget.invokeMethod<void>('reveal');
    } on PlatformException {
      // No launcher on the other end, or no widget placed. Neither is fatal.
    } on MissingPluginException {
      // Desktop previews have no widget host.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    store.removeListener(_onStore);
    _keyController.dispose();
    widget.service.dispose();
    super.dispose();
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  Future<void> _boot() async {
    try {
      final key = await _secrets.readApiKey();
      store.setHasKey(key != null);
      _keyStatus = key == null ? KeyStatus.empty : KeyStatus.stored;
      if (key != null) _keyController.text = key;
      _remindersGranted = await widget.reminders.hasPermission();
      // The widget can be placed before onboarding, so it is redrawn here:
      // the shell's own build only runs once boot has finished.
      if (store.current == null) unawaited(store.refreshWidget());
      // A reminder that opened the app wins over the widget's own pick; both
      // are quotes the reader was promised.
      final tapped = widget.reminders.takePendingQuote();
      if (tapped != null) {
        await _show(tapped);
      } else {
        await _adoptWidgetQuote();
      }
      if (store.hasKey) {
        _scheduled = await widget.reminders.apply(
          store.settings.reminders,
          enabled: _remindersGranted,
        );
        final now = DateTime.now();
        _reminderSyncDay = DateTime(now.year, now.month, now.day);
        if (store.current == null) unawaited(_next());
      }
    } catch (error, stack) {
      // A damaged store or an unreadable key still has to produce a screen.
      debugPrint('boot degraded: $error\n$stack');
    } finally {
      if (mounted) setState(() => _booted = true);
    }
  }

  Future<void> _show(Quote quote) async {
    await store.showQuote(quote);
    if (mounted) setState(() => _entrance = quote.id);
  }

  /// The home widget can move through the quote pool by itself; opening the
  /// app lands on whatever it is showing.
  Future<void> _adoptWidgetQuote() async {
    if (!store.onboarded) return;
    final quote = await store.quoteFromWidget();
    if (quote == null || !mounted) return;
    await _show(quote);
  }

  Future<void> _next() async {
    setState(() => _busy = true);
    final quote = await widget.service.next(slot: _slot);
    _slot++;
    await store.showQuote(quote);
    if (mounted) {
      setState(() {
        _busy = false;
        _entrance = quote.id;
      });
    }
  }

  /// Returns the refusal, or null when the key read a quote.
  Future<ApiException?> _saveKey(String raw) async {
    final key = raw.trim();
    setState(() {
      _busy = true;
      _keyStatus = KeyStatus.checking;
    });
    try {
      final quote = await widget.service.test(key);
      await _secrets.writeApiKey(key);
      store.setHasKey(true);
      await store.showQuote(quote);
      setState(() {
        _keyStatus = KeyStatus.stored;
        _entrance = quote.id;
      });
      await _syncReminders();
      return null;
    } on ApiException catch (error) {
      // A rejected key is still stored so the reader keeps an offline set;
      // the field reports the rejection until the next good key arrives.
      await _secrets.writeApiKey(key);
      store.setHasKey(true);
      setState(() => _keyStatus = KeyStatus.rejected);
      return error;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finishOnboarding(String key) async {
    final error = await _saveKey(key);
    // A refused key keeps the reader on the key card; no connection lets them
    // in with the key stored, to be checked on the next quote.
    if (error != null && error.failure != ApiFailure.network) throw error;
    store.setOnboarded(true);
    if (store.current == null) await _next();
  }

  Future<void> _removeKey() async {
    await _secrets.deleteApiKey();
    store.setHasKey(false);
    _keyController.clear();
    setState(() {
      _keyStatus = KeyStatus.empty;
      _scheduled = 0;
    });
  }

  Future<void> _syncReminders() async {
    _remindersGranted = await widget.reminders.hasPermission();
    final total = await widget.reminders.apply(
      store.settings.reminders,
      enabled: store.hasKey && _remindersGranted,
    );
    if (mounted) setState(() => _scheduled = total);
  }

  Future<void> _requestReminders() async {
    _remindersGranted = await widget.reminders.requestPermission();
    await _syncReminders();
  }

  void _update(DaylineSettings next) => store.updateSettings(next);

  @override
  Widget build(BuildContext context) {
    final systemDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final dark = switch (store.settings.scheme) {
      SchemeChoice.system => systemDark,
      SchemeChoice.light => false,
      SchemeChoice.dark => true,
    };
    final k = dark ? DaylineColors.dark : DaylineColors.light;
    unawaited(store.setWidgetTheme(k));
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'dayline',
      theme: Type.material(k, dark ? Brightness.dark : Brightness.light),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: k.bg,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: k.bg,
          systemNavigationBarIconBrightness: dark
              ? Brightness.light
              : Brightness.dark,
          systemNavigationBarContrastEnforced: false,
        ),
        child: DaylineTheme(
          colors: k,
          isDark: dark,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: _surface(k),
    );
  }

  Widget _surface(DaylineColors k) {
    if (!_booted) return ColoredBox(color: k.bg);
    if (!store.onboarded) {
      return Material(
        color: k.bg,
        child: Onboarding(
          hasKey: store.hasKey,
          onConnect: _finishOnboarding,
          onSkip: () {
            store.setOnboarded(true);
            unawaited(_next());
          },
        ),
      );
    }
    return PopScope(
      // Back belongs to the app, not to the launcher: from saved or settings
      // it returns to today before it considers leaving.
      canPop: _tab == DaylineTab.today,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        setState(() => _tab = DaylineTab.today);
      },
      child: Material(
        color: k.bg,
        child: SafeArea(
          child: Column(
            children: [
              DaylineBar(
                pill: _scheduled > 0
                    ? reminderPill(store.settings, DateTime.now())
                    : null,
              ),
              Expanded(child: _body()),
              DaylineNav(
                current: _tab,
                savedCount: store.saved.length,
                onSelect: (tab) => setState(() => _tab = tab),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    switch (_tab) {
      case DaylineTab.today:
        final quote = store.current;
        return QuoteStage(
          quote: quote,
          saved: quote != null && store.isSaved(quote),
          onNext: _busy ? null : _next,
          onToggleSave: quote == null ? null : () => store.toggleSaved(quote),
          entranceKey: ValueKey(_entrance),
          loading: _busy,
        );
      case DaylineTab.saved:
        return SavedList(
          quotes: store.saved,
          onOpen: (quote) {
            unawaited(store.showQuote(quote));
            setState(() {
              _tab = DaylineTab.today;
              _entrance = 'saved-${quote.id}';
            });
          },
          onRemove: store.removeSaved,
          onRestore: store.toggleSaved,
        );
      case DaylineTab.settings:
        return SettingsScreen(
          settings: store.settings,
          keyController: _keyController,
          keyStatus: _keyStatus,
          keyBusy: _busy,
          keyNote: widget.service.lastFailure?.copy,
          onSubmitKey: () => _saveKey(_keyController.text),
          onRemoveKey: _removeKey,
          onScheme: (scheme) =>
              _update(store.settings.copyWith(scheme: scheme)),
          onToggleTopic: _toggleTopic,
          onReminders: (plan) {
            _update(store.settings.copyWith(reminders: plan));
            unawaited(_syncReminders());
          },
          onRequestReminders: _requestReminders,
          onWidgetToggle: (widget) {
            _update(store.settings.copyWith(widget: widget));
            unawaited(store.refreshWidget());
          },
          onClearSaved: () {
            for (final quote in [...store.saved]) {
              unawaited(store.removeSaved(quote));
            }
          },
          remindersEnabled: store.hasKey,
          remindersGranted: _remindersGranted,
          scheduled: _scheduled,
        );
    }
  }

  void _toggleTopic(String topic) {
    final topics = {...store.settings.topics};
    if (!topics.remove(topic)) topics.add(topic);
    if (topics.isEmpty) return;
    _update(store.settings.copyWith(topics: topics));
  }
}
