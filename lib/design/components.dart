import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// The one primary action on a screen: green, full height, a verb.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  /// Replaces the icon with a spinner and quiets the block while work runs.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: enabled || busy ? k.btn : k.btn.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(Space.radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy) ...[
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: k.btnInk.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(width: Space.x3),
                ] else if (icon != null) ...[
                  Icon(icon, size: 20, color: k.btnInk),
                  const SizedBox(width: Space.x2),
                ],
                Text(label.toUpperCase(), style: Type.action(k.btnInk)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A square icon toggle that sits beside the primary action. Lavender when
/// on, the selection colour, so green stays the one primary action.
class IconToggle extends StatelessWidget {
  const IconToggle({
    super.key,
    required this.on,
    required this.onTap,
    required this.icon,
    required this.iconOn,
    required this.label,
  });

  final bool on;
  final VoidCallback? onTap;
  final IconData icon;
  final IconData iconOn;
  final String label;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Semantics(
      button: true,
      toggled: on,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: on ? k.accent : k.surface,
        borderRadius: BorderRadius.circular(Space.radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 56,
            height: 56,
            child: AnimatedSwitcher(
              duration: Motion.change,
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Icon(
                on ? iconOn : icon,
                key: ValueKey(on),
                size: 22,
                color: on ? k.onAccent : k.ink2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Screen title for the list screens, with an optional quiet count.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.text, {super.key, this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(text, style: Type.heading(k.ink)),
          if (trailing != null) ...[
            const SizedBox(width: Space.x2),
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                trailing!,
                style: Type.mono(k.ink3, size: 11, weight: FontWeight.w400),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Section label above a group.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.x1, 0, Space.x1, Space.x3),
      child: Row(
        children: [
          Expanded(child: Text(text.toUpperCase(), style: Type.label(k.ink3))),
          ?trailing,
        ],
      ),
    );
  }
}

/// Rows that belong together, on one quiet surface, split by hairlines.
class Group extends StatelessWidget {
  const Group({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    return Material(
      color: k.surface,
      borderRadius: BorderRadius.circular(Space.radius),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.only(left: Space.x4),
                child: Hairline(),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// One row in a [Group]: a title, an optional line under it, a control.
class GroupRow extends StatelessWidget {
  const GroupRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.x4,
          vertical: Space.x2,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: Type.body(danger ? k.error : k.ink)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: Type.caption(k.ink3)),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: Space.x3),
              trailing!,
            ],
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}

/// On/off control. Green track when on, matching the primary action.
class DaylineSwitch extends StatelessWidget {
  const DaylineSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    final enabled = onChanged != null;
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        // The pill is 28dp tall; the target around it is the 48 the platform
        // asks for, without changing the row's visual weight.
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Opacity(
              opacity: enabled ? 1 : 0.4,
              child: AnimatedContainer(
                duration: Motion.change,
                curve: Curves.easeOut,
                width: 48,
                height: 28,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: value ? k.btn : k.line,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: AnimatedAlign(
                  duration: Motion.change,
                  curve: Curves.easeOutBack,
                  alignment: value
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: value ? k.btnInk : k.bg,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// − value + with the ends disabled at the bounds.
class ValueStepper extends StatelessWidget {
  const ValueStepper({
    super.key,
    required this.value,
    required this.display,
    required this.onChanged,
    required this.min,
    required this.max,
    required this.label,
  });

  final int value;
  final String display;
  final ValueChanged<int>? onChanged;
  final int min;
  final int max;
  final String label;

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    Widget end(IconData icon, int next, String name) {
      final enabled = onChanged != null && next >= min && next <= max;
      return Semantics(
        button: true,
        enabled: enabled,
        label: '$name $label',
        child: InkResponse(
          onTap: enabled ? () => onChanged!(next) : null,
          radius: 22,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 18,
              color: enabled ? k.ink : k.ink3.withValues(alpha: 0.4),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: k.bg,
        borderRadius: BorderRadius.circular(Space.radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          end(Icons.remove_rounded, value - 1, 'decrease'),
          SizedBox(
            width: 52,
            child: Text(
              display,
              textAlign: TextAlign.center,
              style: Type.mono(k.ink, size: 13, weight: FontWeight.w700),
            ),
          ),
          end(Icons.add_rounded, value + 1, 'increase'),
        ],
      ),
    );
  }
}

/// Hairline used only where a list needs a separator.
class Hairline extends StatelessWidget {
  const Hairline({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: DaylineTheme.colorsOf(context).line);
  }
}
