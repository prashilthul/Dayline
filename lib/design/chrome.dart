import 'package:material_ui/material_ui.dart';

import '../data/settings.dart';
import 'theme.dart';
import 'tokens.dart';

enum SophiaTab { today, saved, settings }

/// Brand line and the reminder state. The pill is the only chrome that
/// reports on the machinery, and it disappears when reminders are off.
class SophiaBar extends StatelessWidget {
  const SophiaBar({super.key, required this.pill});

  final String? pill;

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: k.line))),
      child: Row(
        children: [
          Text('sophia', style: TextStyle(fontFamily: Type.family, fontSize: 12.5, fontWeight: FontWeight.w700, color: k.ink, letterSpacing: 0.3)),
          Container(
            width: 7,
            height: 14,
            margin: const EdgeInsets.only(left: 6),
            color: k.accent,
          ),
          const Spacer(),
          if (pill != null)
            Semantics(
              label: 'Reminders: $pill',
              child: Container(
                height: 26,
                padding: const EdgeInsets.symmetric(horizontal: Space.x2),
                decoration: BoxDecoration(color: k.pill, borderRadius: BorderRadius.circular(Space.radius)),
                child: Row(
                  children: [
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: k.live, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text(pill!, style: Type.label(k.pillInk)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SophiaNav extends StatelessWidget {
  const SophiaNav({super.key, required this.current, required this.onSelect, this.savedCount = 0});

  final SophiaTab current;
  final ValueChanged<SophiaTab> onSelect;
  final int savedCount;

  static const Map<SophiaTab, String> _labels = {
    SophiaTab.today: 'today',
    SophiaTab.saved: 'saved',
    SophiaTab.settings: 'settings',
  };

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    return Container(
      height: 58,
      decoration: BoxDecoration(border: Border(top: BorderSide(color: k.line))),
      child: Row(
        children: [
          for (final tab in SophiaTab.values)
            Expanded(
              child: Semantics(
                selected: current == tab,
                button: true,
                child: InkWell(
                  onTap: () => onSelect(tab),
                  child: AnimatedContainer(
                    duration: Motion.route,
                    curve: Curves.easeOut,
                    color: current == tab ? k.band : Colors.transparent,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (current == tab)
                          Positioned(
                            top: 0,
                            child: Container(width: 22, height: 2, color: k.accentInk),
                          ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _labels[tab]!.toUpperCase(),
                              style: Type.label(current == tab ? k.ink : k.ink3),
                            ),
                            if (tab == SophiaTab.saved && savedCount > 0)
                              Padding(
                                padding: const EdgeInsets.only(left: Space.x1),
                                child: Text('$savedCount', style: Type.mono(current == tab ? k.ink2 : k.ink3, size: 8)),
                              ),
                          ],
                        ),
                      ],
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

String? reminderPill(SophiaSettings settings, DateTime now) {
  if (settings.reminders.perDay == 0) return null;
  final plan = settings.reminders;
  final from = DateTime.now();
  final today = DateTime(from.year, from.month, from.day);
  final upcoming = plan.timesFor(now).where((time) => time.isAfter(now)).toList();
  if (upcoming.isEmpty) {
    final tomorrow = plan.timesFor(today.add(const Duration(days: 1)));
    if (tomorrow.isEmpty) return null;
    return 'next ${_hhmm(tomorrow.first)}';
  }
  return 'next ${_hhmm(upcoming.first)}';
}

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';