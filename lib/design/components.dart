import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// The one primary action. A full-bleed block whose left side advances the
/// quote and whose right side is the save toggle. Two targets, one control,
/// no extra rows of buttons.
class ActionBlock extends StatelessWidget {
  const ActionBlock({
    super.key,
    required this.label,
    required this.onPressed,
    required this.onToggleSave,
    required this.saved,
    this.hint = '↵',
  });

  final String label;
  final String hint;
  final VoidCallback? onPressed;
  final VoidCallback? onToggleSave;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    final enabled = onPressed != null;
    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      height: 60,
      decoration: BoxDecoration(
        color: enabled ? k.btn : k.btn.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(Space.radius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: label,
              child: InkWell(
                onTap: enabled ? onPressed : null,
                child: Padding(
                  padding: const EdgeInsets.only(left: Space.x4, right: 58),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Type.action(k.btnInk),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 18, left: Space.x2),
                        child: _Key(hint: hint, on: k.keyBg, ink: k.keyInk),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _SaveQuadrant(saved: saved, onTap: onToggleSave, colors: k),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.hint, required this.on, required this.ink});

  final String hint;
  final Color on;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: on, borderRadius: BorderRadius.circular(2)),
      child: Text(hint, style: Type.key(ink)),
    );
  }
}

class _SaveQuadrant extends StatelessWidget {
  const _SaveQuadrant({required this.saved, required this.onTap, required this.colors});

  final bool saved;
  final VoidCallback? onTap;
  final SophiaColors colors;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: saved,
      label: saved ? 'Saved, tap to remove' : 'Save this quote',
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.quick,
          width: 46,
          height: double.infinity,
          alignment: Alignment.center,
          color: saved ? colors.live : colors.btnInk.withValues(alpha: 0.08),
          child: AnimatedContainer(
            duration: Motion.quick,
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: saved ? colors.btnInk : colors.btnInk.withValues(alpha: 0.55),
              ),
              color: saved ? colors.btnInk : Colors.transparent,
            ),
          ),
        ),
      ),
    );
  }
}

/// The flow's one action, for screens that have no save quadrant to fold in.
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.label, required this.onPressed, this.hint = '↵'});

  final String label;
  final String hint;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: Space.x4),
          decoration: BoxDecoration(
            color: enabled ? k.btn : k.btn.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(Space.radius),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Type.action(k.btnInk),
                ),
              ),
              Container(
                width: 24,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: k.keyBg, borderRadius: BorderRadius.circular(2)),
                child: Text(hint, style: Type.key(k.keyInk)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Section label used by settings groups and the saved list.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final k = SophiaTheme.colorsOf(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x3),
      child: Row(
        children: [
          Expanded(child: Text(text.toUpperCase(), style: Type.label(k.ink3))),
          ?trailing,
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
    return Container(height: 1, color: SophiaTheme.colorsOf(context).line);
  }
}