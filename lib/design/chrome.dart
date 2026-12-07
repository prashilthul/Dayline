import 'package:material_ui/material_ui.dart';

import '../data/settings.dart';
import 'theme.dart';
import 'tokens.dart';

enum DaylineTab { today, saved, settings }

/// Brand line and the reminder state. The pill is the only chrome that
/// reports on the machinery, and it disappears when reminders are off.
class DaylineBar extends StatelessWidget {
  const DaylineBar({super.key, required this.pill});

  final String? pill;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
        child: Row(
          children: [
            const BrandMark(),
            const Spacer(),
            if (pill != null)
              Semantics(
                label: 'Reminders: $pill',
                excludeSemantics: true,
                child: Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: Space.x3),
                  decoration: BoxDecoration(color: k.surface, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      Container(width: 6, height: 6, decoration: BoxDecoration(color: k.live, shape: BoxShape.circle)),
                      const SizedBox(width: Space.x2),
                      Text(pill!, style: Type.mono(k.ink2, size: 10, weight: FontWeight.w400)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The word and the lavender cursor block, the same wherever the brand shows.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('dayline', style: Type.mono(k.ink, size: 12.5).copyWith(letterSpacing: 0.3)),
        Container(width: 7, height: 14, margin: const EdgeInsets.only(left: 6), color: k.accent),
      ],
    );
  }
}

/// Three destinations, icon over label. The active one is ink with a short
/// lavender bar above it, the same mark the onboarding progress uses.
class DaylineNav extends StatelessWidget {
  const DaylineNav({super.key, required this.current, required this.onSelect, this.savedCount = 0});

  final DaylineTab current;
  final ValueChanged<DaylineTab> onSelect;
  final int savedCount;

  static const Map<DaylineTab, (String, IconData, IconData)> _items = {
    DaylineTab.today: ('today', Icons.format_quote_outlined, Icons.format_quote_rounded),
    DaylineTab.saved: ('saved', Icons.bookmark_border_rounded, Icons.bookmark_rounded),
    DaylineTab.settings: ('settings', Icons.tune_outlined, Icons.tune_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return SizedBox(
      height: 68,
      child: Row(
        children: [
          for (final tab in DaylineTab.values)
            Expanded(
              child: Semantics(
                selected: current == tab,
                button: true,
                label: tab == DaylineTab.saved && savedCount > 0
                    ? '${_items[tab]!.$1}, $savedCount quotes'
                    : _items[tab]!.$1,
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => onSelect(tab),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: Motion.route,
                        curve: Curves.easeOutCubic,
                        width: current == tab ? 20 : 0,
                        height: 3,
                        decoration: BoxDecoration(color: k.accent, borderRadius: BorderRadius.circular(2)),
                      ),
                      const SizedBox(height: Space.x2),
                      Icon(
                        current == tab ? _items[tab]!.$3 : _items[tab]!.$2,
                        size: 22,
                        color: current == tab ? k.ink : k.ink3,
                      ),
                      const SizedBox(height: Space.x1),
                      Text(
                        tab == DaylineTab.saved && savedCount > 0
                            ? '${_items[tab]!.$1.toUpperCase()} $savedCount'
                            : _items[tab]!.$1.toUpperCase(),
                        style: Type.label(current == tab ? k.ink : k.ink3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String? reminderPill(DaylineSettings settings, DateTime now) {
  if (settings.reminders.perDay == 0) return null;
  final plan = settings.reminders;
  final today = DateTime(now.year, now.month, now.day);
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