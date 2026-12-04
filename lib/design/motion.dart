import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// State change: a short cross-fade so the reader sees the old quote leave and
/// the new one arrive. Under reduced motion both collapse to a single frame.
class QuoteChange extends StatelessWidget {
  const QuoteChange({super.key, required this.progress, required this.child});

  /// 0 = the old quote fully shown, 1 = the new quote fully shown.
  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) return child;
    final t = progress.clamp(0.0, 1.0);
    return Opacity(
      opacity: Curves.easeOut.transform(1 - t) * 0.6 + 0.4,
      child: Transform.translate(offset: Offset(0, -18 * t), child: child),
    );
  }
}

/// Entrance: the quote words rise into place once, in reading order.
class WordRise extends StatefulWidget {
  const WordRise({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<WordRise> createState() => _WordRiseState();
}

class _WordRiseState extends State<WordRise> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _c.forward();
  }

  @override
  void didUpdateWidget(covariant WordRise oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.child.key != oldWidget.child.key) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_c.value);
        return Opacity(
          opacity: math.min(1, t * 1.4),
          child: Transform.translate(offset: Offset(0, 8 * (1 - t)), child: child),
        );
      },
      child: widget.child,
    );
  }
}
