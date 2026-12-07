import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/quote.dart';
import '../../data/settings.dart';
import '../../design/components.dart';
import '../../design/key_field.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

/// Everything the app needs to be told once: taste, hours, key, data.
/// Every section is a label over one group, and every group is built from
/// the same row, switch and stepper.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.keyController,
    required this.keyStatus,
    required this.keyBusy,
    required this.onSubmitKey,
    required this.onRemoveKey,
    required this.onScheme,
    required this.onToggleTopic,
    required this.onReminders,
    required this.onRequestReminders,
    required this.onWidgetToggle,
    required this.onClearSaved,
    required this.remindersEnabled,
    required this.remindersGranted,
    required this.scheduled,
  });

  final DaylineSettings settings;
  final TextEditingController keyController;
  final KeyStatus keyStatus;
  final bool keyBusy;
  final VoidCallback onSubmitKey;
  final VoidCallback onRemoveKey;
  final ValueChanged<SchemeChoice> onScheme;
  final ValueChanged<String> onToggleTopic;
  final ValueChanged<ReminderPlan> onReminders;
  final VoidCallback onRequestReminders;
  final ValueChanged<WidgetSettings> onWidgetToggle;
  final VoidCallback onClearSaved;
  final bool remindersEnabled;
  final bool remindersGranted;
  final int scheduled;

  static const _gap = SizedBox(height: Space.x8);

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    final plan = settings.reminders;
    final remindersOn = remindersEnabled && remindersGranted && plan.perDay > 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.gutter, Space.x4, Space.gutter, Space.x8),
      children: [
        const ScreenTitle('settings'),
        const SectionLabel('appearance'),
        _SchemeSegmented(value: settings.scheme, onChanged: onScheme),
        _gap,
        SectionLabel(
          'topics',
          trailing: Text(
            '${settings.topics.length} of ${daylineTopics.length}',
            style: Type.mono(k.ink3, size: 10, weight: FontWeight.w400),
          ),
        ),
        Wrap(
          spacing: Space.x2,
          runSpacing: Space.x2,
          children: [
            for (final topic in daylineTopics)
              _TopicChip(
                label: topic,
                on: settings.topics.contains(topic),
                onTap: () => onToggleTopic(topic),
              ),
          ],
        ),
        _gap,
        const SectionLabel('reminders'),
        Group(
          children: [
            GroupRow(
              title: 'remind me',
              subtitle: !remindersEnabled
                  ? 'needs a key first'
                  : plan.perDay == 0
                      ? 'off'
                      : remindersGranted
                          ? '$scheduled scheduled · ${plan.random ? 'random' : 'even'} times'
                          : 'allow notifications to start',
              trailing: DaylineSwitch(
                label: 'remind me',
                value: remindersOn,
                onChanged: remindersEnabled ? (value) => _toggleReminders(value, plan) : null,
              ),
            ),
            GroupRow(
              title: 'per day',
              trailing: ValueStepper(
                label: 'reminders per day',
                value: plan.perDay,
                display: '${plan.perDay}',
                min: 1,
                max: ReminderPlan.maxPerDay,
                onChanged: remindersOn ? (value) => onReminders(plan.copyWith(perDay: value)) : null,
              ),
            ),
            GroupRow(
              title: 'from',
              trailing: ValueStepper(
                label: 'start hour',
                value: plan.startHour,
                display: _hh(plan.startHour),
                min: 0,
                max: 23,
                onChanged: remindersOn ? (hour) => onReminders(plan.copyWith(startHour: hour)) : null,
              ),
            ),
            GroupRow(
              title: 'until',
              trailing: ValueStepper(
                label: 'end hour',
                value: plan.endHour,
                display: _hh(plan.endHour),
                min: 1,
                max: 24,
                onChanged: remindersOn ? (hour) => onReminders(plan.copyWith(endHour: hour)) : null,
              ),
            ),
            GroupRow(
              title: 'random hours',
              subtitle: plan.random ? 'the time is rolled each day' : 'evenly spaced inside the window',
              trailing: DaylineSwitch(
                label: 'random hours',
                value: plan.random,
                onChanged: remindersOn ? (value) => onReminders(plan.copyWith(random: value)) : null,
              ),
            ),
          ],
        ),
        _gap,
        const SectionLabel('home screen widget'),
        Group(
          children: [
            GroupRow(
              title: 'show the author',
              trailing: DaylineSwitch(
                label: 'show the author',
                value: settings.widget.showAuthor,
                onChanged: (value) => onWidgetToggle(settings.widget.copyWith(showAuthor: value)),
              ),
            ),
            GroupRow(
              title: 'match the app',
              subtitle: 'show the quote you are reading',
              trailing: DaylineSwitch(
                label: 'match the app',
                value: settings.widget.followApp,
                onChanged: (value) => onWidgetToggle(settings.widget.copyWith(followApp: value)),
              ),
            ),
          ],
        ),
        _gap,
        const SectionLabel('api key'),
        KeyField(controller: keyController, onSubmit: onSubmitKey, status: keyStatus, busy: keyBusy),
        _gap,
        const SectionLabel('data'),
        Group(
          children: [
            _ConfirmRow(
              label: 'remove key from this device',
              confirm: 'tap again to remove the key',
              onConfirmed: onRemoveKey,
            ),
            _ConfirmRow(
              label: 'clear saved quotes',
              confirm: 'tap again to clear them all',
              onConfirmed: onClearSaved,
            ),
          ],
        ),
      ],
    );
  }

  void _toggleReminders(bool value, ReminderPlan plan) {
    if (!value) {
      onReminders(plan.copyWith(perDay: 0));
      return;
    }
    if (plan.perDay == 0) onReminders(plan.copyWith(perDay: 3));
    if (!remindersGranted) onRequestReminders();
  }

  static String _hh(int value) => '${value.toString().padLeft(2, '0')}:00';
}

class _SchemeSegmented extends StatelessWidget {
  const _SchemeSegmented({required this.value, required this.onChanged});

  final SchemeChoice value;
  final ValueChanged<SchemeChoice> onChanged;

  static const Map<SchemeChoice, String> _labels = {
    SchemeChoice.system: 'system',
    SchemeChoice.light: 'light',
    SchemeChoice.dark: 'dark',
  };

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: k.surface, borderRadius: BorderRadius.circular(Space.radius)),
      child: Row(
        children: [
          for (final choice in SchemeChoice.values)
            Expanded(
              child: Semantics(
                selected: value == choice,
                button: true,
                child: GestureDetector(
                  onTap: () => onChanged(choice),
                  child: AnimatedContainer(
                    duration: Motion.change,
                    curve: Curves.easeOut,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == choice ? k.accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(Space.radius - 4),
                    ),
                    child: Text(
                      _labels[choice]!.toUpperCase(),
                      style: Type.label(value == choice ? k.onAccent : k.ink3),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Semantics(
      selected: on,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.change,
          curve: Curves.easeOut,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: Space.x4),
          decoration: BoxDecoration(
            color: on ? k.accent : k.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (on) ...[
                Icon(Icons.check_rounded, size: 14, color: k.onAccent),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Type.mono(on ? k.onAccent : k.ink2, size: 12, weight: on ? FontWeight.w700 : FontWeight.w400),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A destructive row that asks twice: the first tap arms it, the second
/// within a few seconds carries it out.
class _ConfirmRow extends StatefulWidget {
  const _ConfirmRow({required this.label, required this.confirm, required this.onConfirmed});

  final String label;
  final String confirm;
  final VoidCallback onConfirmed;

  @override
  State<_ConfirmRow> createState() => _ConfirmRowState();
}

class _ConfirmRowState extends State<_ConfirmRow> {
  Timer? _armed;

  @override
  void dispose() {
    _armed?.cancel();
    super.dispose();
  }

  void _tap() {
    if (_armed != null) {
      _armed!.cancel();
      setState(() => _armed = null);
      widget.onConfirmed();
      return;
    }
    setState(() => _armed = Timer(const Duration(seconds: 3), () {
          if (mounted) setState(() => _armed = null);
        }));
  }

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    final armed = _armed != null;
    return Semantics(
      button: true,
      liveRegion: true,
      child: GroupRow(
        title: armed ? widget.confirm : widget.label,
        danger: true,
        onTap: _tap,
        trailing: Icon(
          armed ? Icons.warning_amber_rounded : Icons.chevron_right_rounded,
          size: 20,
          color: armed ? k.error : k.ink3,
        ),
      ),
    );
  }
}
