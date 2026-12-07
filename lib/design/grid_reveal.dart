import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// The three-beat reveal: a grid of pieces flies in and merges into one plate,
/// the plate locks with a small pulse, then it wipes away and the content
/// settles underneath. Used where a surface arrives as a whole (a new quote, a
/// quote opened from the saved list).
///
/// Under reduced motion the content is simply there.
class GridReveal extends StatefulWidget {
  const GridReveal({
    super.key,
    required this.trigger,
    required this.child,
    this.columns = 6,
    this.rows = 4,
    this.duration = const Duration(milliseconds: 880),
  });

  /// Any change replays the sequence without rebuilding the child.
  final Object trigger;

  final Widget child;
  final int columns;
  final int rows;
  final Duration duration;

  @override
  State<GridReveal> createState() => _GridRevealState();
}

class _GridRevealState extends State<GridReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration);

  /// Fixed per cell, so the entrance is loose, not mechanical.
  late final List<double> _drift = List.generate(
    widget.columns * widget.rows,
    (i) => (math.sin(i * 12.9898) * 43758.5453) % 1,
  );

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void didUpdateWidget(GridReveal old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = DaylineTheme.colorsOf(context);
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final p = _c.value;
        // Beat 1 settles by .55, beat 2 holds to .70, beat 3 wipes up to .86.
        final wipe = const Interval(0.7, 0.86, curve: Curves.easeInCubic).transform(p);
        final content = Curves.easeOutCubic.transform(const Interval(0.7, 0.94).transform(p));
        // A short pulse as the plate locks, like a stamp landing.
        final lock = const Interval(0.55, 0.7, curve: Curves.easeOut).transform(p);
        final pulse = math.sin(lock * math.pi) * 0.015;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            Opacity(
              opacity: content,
              child: Transform.translate(offset: Offset(0, 10 * (1 - content)), child: child),
            ),
            if (wipe < 1)
              IgnorePointer(
                child: ClipRect(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final size = box.biggest;
                      return Transform.translate(
                        offset: Offset(0, -size.height * wipe),
                        child: Transform.scale(
                          scale: 1 + pulse,
                          child: _Plate(
                            size: size,
                            columns: widget.columns,
                            rows: widget.rows,
                            progress: p,
                            drift: _drift,
                            color: k.accent,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
      child: widget.child,
    );
  }
}

class _Plate extends StatelessWidget {
  const _Plate({
    required this.size,
    required this.columns,
    required this.rows,
    required this.progress,
    required this.drift,
    required this.color,
  });

  final Size size;
  final int columns;
  final int rows;
  final double progress;
  final List<double> drift;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cell = Size(size.width / columns, size.height / rows);
    final center = Offset(columns / 2, rows / 2);
    final reach = math.max(size.width, size.height) * 0.18;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (var r = 0; r < rows; r++)
          for (var c = 0; c < columns; c++)
            () {
              final i = r * columns + c;
              final d = drift[i % drift.length].abs();
              // A radial wave from the middle out, each cell a little late.
              final distance = (Offset(c + 0.5, r + 0.5) - center).distance / center.distance;
              final delay = distance * 0.14 + d * 0.05;
              final local = ((progress - delay) / 0.36).clamp(0.0, 1.0);
              if (local <= 0) return const SizedBox.shrink();
              final e = Curves.easeOutBack.transform(local);
              final out = Offset(c + 0.5 - center.dx, r + 0.5 - center.dy);
              final dir = out.distance == 0 ? const Offset(0, 0.2) : out / out.distance;
              final radius = cell.shortestSide * 0.5 * (1 - e);
              return Positioned(
                left: c * cell.width,
                top: r * cell.height,
                width: cell.width,
                height: cell.height,
                child: Transform.translate(
                  offset: dir * reach * (1 - e) + Offset(0, -16 * (1 - e)) * d,
                  child: Transform.rotate(
                    angle: (d - 0.5) * 0.5 * (1 - e),
                    child: Transform.scale(
                      // Peaks just over 1 as the pieces meet, so no seams.
                      scale: 0.45 + 0.59 * e,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(radius),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }(),
      ],
    );
  }
}

/// A [GridReveal] that plays whenever [trigger] changes.
class GridRevealOn extends StatelessWidget {
  const GridRevealOn({
    super.key,
    required this.trigger,
    required this.child,
    this.columns = 6,
    this.rows = 4,
  });

  final Object trigger;
  final Widget child;
  final int columns;
  final int rows;

  @override
  Widget build(BuildContext context) =>
      GridReveal(trigger: trigger, columns: columns, rows: rows, child: child);
}
