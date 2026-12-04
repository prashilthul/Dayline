import 'package:material_ui/material_ui.dart';

import '../../data/quote.dart';
import '../../data/settings.dart';
import '../../design/components.dart';
import '../../design/key_field.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

/// Everything the app needs to be told once: taste, hours, key, data.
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

  final SophiaSettings settings;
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

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.gutter, Space.x5, Space.gutter, Space.x6),
      children: [
        Text('settings', style: Type.heading(k.ink)),
        const SizedBox(height: Space.x6),
        SectionLabel('appearance'),
        _SchemeSegmented(value: settings.scheme, onChanged: onScheme),
        const SizedBox(height: Space.x6),
        SectionLabel('topics', trailing: _TopicCount(count: settings.topics.length, colors: k)),
        Wrap(
          spacing: Space.x2,
          runSpacing: Space.x2,
          children: [
            for (final topic in sophiaTopics)
              _TopicChip(
                label: topic,
                on: settings.topics.contains(topic),
                onTap: () => onToggleTopic(topic),
              ),
          ],
        ),
        const SizedBox(height: Space.x6),
        SectionLabel('reminders'),
        _Reminders(
          plan: settings.reminders,
          enabled: remindersEnabled,
          granted: remindersGranted,
          scheduled: scheduled,
          onChanged: onReminders,
          onRequest: onRequestReminders,
        ),
        const SizedBox(height: Space.x6),
        SectionLabel('home screen'),
        _ToggleRow(
          title: 'author under the quote',
          value: settings.widget.showAuthor,
          onChanged: (value) => onWidgetToggle(settings.widget.copyWith(showAuthor: value)),
        ),
        _ToggleRow(
          title: 'follow the quote on screen',
          value: settings.widget.followApp,
          onChanged: (value) => onWidgetToggle(settings.widget.copyWith(followApp: value)),
        ),
        const SizedBox(height: Space.x6),
        SectionLabel('key'),
        KeyField(controller: keyController, onSubmit: onSubmitKey, status: keyStatus, busy: keyBusy),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: onRemoveKey,
            style: TextButton.styleFrom(foregroundColor: k.ink3, padding: EdgeInsets.zero),
            child: Text('remove key from this device', style: Type.body(k.ink3)),
          ),
        ),
        const SizedBox(height: Space.x6),
        SectionLabel('data'),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: onClearSaved,
            style: TextButton.styleFrom(foregroundColor: k.ink3, padding: EdgeInsets.zero),
            child: Text('clear saved quotes', style: Type.body(k.ink3)),
          ),
        ),
      ],
    );
  }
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
    final k = SophiaTheme.colorsOf(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: k.line),
        borderRadius: BorderRadius.circular(Space.radius),
      ),
      child: Row(
        children: [
          for (final choice in SchemeChoice.values)
            Expanded(
              child: Semantics(
                selected: value == choice,
                button: true,
                child: InkWell(
                  onTap: () => onChanged(choice),
                  child: AnimatedContainer(
                    duration: Motion.quick,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == choice ? k.accentSoft : Colors.transparent,
                      borderRadius: BorderRadius.circular(Space.radius - 0.5),
                    ),
                    child: Text(_labels[choice]!.toUpperCase(), style: Type.label(k.ink)),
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
    final k = SophiaTheme.colorsOf(context);
    return Semantics(
      selected: on,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Space.radius),
        child: AnimatedContainer(
          duration: Motion.quick,
          padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x3),
          decoration: BoxDecoration(
            border: Border.all(color: on ? k.accentInk : k.line),
            color: on ? k.band : Colors.transparent,
            borderRadius: BorderRadius.circular(Space.radius),
          ),
          child: Text(label, style: Type.label(k.ink)),
        ),
      ),
    );
  }
}

class _TopicCount extends StatelessWidget {
  const _TopicCount({required this.count, required this.colors});

  final int count;
  final SophiaColors colors;

  @override
  Widget build(BuildContext context) => Text('$count of ${sophiaTopics.length}', style: Type.mono(colors.ink3, size: 9));
}

class _Reminders extends StatelessWidget {
  const _Reminders({
    required this.plan,
    required this.enabled,
    required this.granted,
    required this.scheduled,
    required this.onChanged,
    required this.onRequest,
  });

  final ReminderPlan plan;
  final bool enabled;
  final bool granted;
  final int scheduled;
  final ValueChanged<ReminderPlan> onChanged;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ToggleRow(
          title: 'remind me',
          subtitle: enabled
              ? (granted ? '$scheduled scheduled · random times' : 'permission needed')
              : 'off',
          value: enabled,
          onChanged: (value) => value ? onRequest() : onChanged(plan),
        ),
        const SizedBox(height: Space.x2),
        _Stepper(
          label: 'per day',
          value: plan.perDay,
          onChanged: (value) => onChanged(plan.copyWith(perDay: value)),
        ),
        _HourRow(
          label: 'from',
          hour: plan.startHour,
          onChanged: (hour) => onChanged(plan.copyWith(startHour: hour)),
        ),
        _HourRow(
          label: 'until',
          hour: plan.endHour,
          onChanged: (hour) => onChanged(plan.copyWith(endHour: hour)),
        ),
        _ToggleRow(
          title: 'random hours',
          subtitle: plan.random ? 'the time is rolled, not fixed' : 'evenly spaced inside the window',
          value: plan.random,
          onChanged: (value) => onChanged(plan.copyWith(random: value)),
        ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, required this.onChanged});

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    return _Row(
      title: label,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MiniButton(symbol: '−', onTap: () => onChanged(value - 1)),
          SizedBox(width: 36, child: Text('$value', textAlign: TextAlign.center, style: Type.body(k.ink))),
          _MiniButton(symbol: '+', onTap: () => onChanged(value + 1)),
        ],
      ),
    );
  }
}

class _HourRow extends StatelessWidget {
  const _HourRow({required this.label, required this.hour, required this.onChanged});

  final String label;
  final int hour;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    return _Row(
      title: label,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MiniButton(symbol: '−', onTap: () => onChanged(hour - 1)),
          SizedBox(width: 52, child: Text(_hh(hour), textAlign: TextAlign.center, style: Type.body(k.ink))),
          _MiniButton(symbol: '+', onTap: () => onChanged(hour + 1)),
        ],
      ),
    );
  }

  String _hh(int value) => '${value.clamp(0, 24).toString().padLeft(2, '0')}:00';
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({required this.symbol, required this.onTap});

  final String symbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    return Semantics(
      button: true,
      label: symbol == '+' ? 'increase' : 'decrease',
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: k.line),
            borderRadius: BorderRadius.circular(Space.radius),
          ),
          child: Text(symbol, style: TextStyle(fontFamily: Type.family, fontSize: 14, color: k.ink)),
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({required this.title, required this.value, required this.onChanged, this.subtitle});

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    return _Row(
      title: title,
      subtitle: subtitle,
      onTap: () => onChanged(!value),
      trailing: Semantics(
        toggled: value,
        label: title,
        child: InkWell(
          onTap: () => onChanged(!value),
          child: AnimatedContainer(
            duration: Motion.quick,
            width: 44,
            height: 26,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: value ? k.btn : Colors.transparent,
              border: Border.all(color: value ? k.btn : k.line),
              borderRadius: BorderRadius.circular(13),
            ),
            child: AnimatedAlign(
              duration: Motion.quick,
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: value ? k.btnInk : k.ink3,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.title, this.subtitle, this.trailing, this.onTap});

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.x3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Type.body(k.ink)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: Type.body(k.ink3).copyWith(fontSize: 11)),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}