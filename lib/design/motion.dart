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

/// Entrance for display type. The sentence is the unit, so the words arrive in
/// reading order instead of the whole block landing at once. Under reduced
/// motion the line is simply there.
class StaggerText extends StatefulWidget {
  const StaggerText({
    super.key,
    required this.text,
    required this.style,
    this.delay = Duration.zero,
    this.stagger = const Duration(milliseconds: 55),
    this.wordDuration = const Duration(milliseconds: 460),
  });

  final String text;
  final TextStyle style;
  final Duration delay;
  final Duration stagger;
  final Duration wordDuration;

  @override
  State<StaggerText> createState() => _StaggerTextState();
}

class _StaggerTextState extends State<StaggerText> with SingleTickerProviderStateMixin {
  List<String> get _words => widget.text.split(' ').where((word) => word.isNotEmpty).toList();

  late final Duration _total = widget.delay +
      widget.wordDuration +
      widget.stagger * (_words.length - 1).clamp(0, 64);

  late final AnimationController _c =
      AnimationController(vsync: this, duration: _total)..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce || words.isEmpty) {
      return Text(widget.text, style: widget.style, textAlign: TextAlign.center);
    }
    final size = widget.style.fontSize ?? 16;
    final spacing = math.max(0.0, size * 0.6 + (widget.style.letterSpacing ?? 0));
    final total = _total.inMilliseconds.toDouble();
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: spacing,
      runSpacing: size * 0.12,
      children: [
        for (var i = 0; i < words.length; i++)
          _Word(
            word: words[i],
            style: widget.style,
            animation: _c,
            start: (widget.delay.inMilliseconds + i * widget.stagger.inMilliseconds) / total,
            span: widget.wordDuration.inMilliseconds / total,
            lift: size * 0.34,
          ),
      ],
    );
  }
}

class _Word extends StatelessWidget {
  const _Word({
    required this.word,
    required this.style,
    required this.animation,
    required this.start,
    required this.span,
    required this.lift,
  });

  final String word;
  final TextStyle style;
  final Animation<double> animation;
  final double start;
  final double span;
  final double lift;

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(
      parent: animation,
      curve: Interval(start.clamp(0.0, 1.0), (start + span).clamp(0.0, 1.0), curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: curve,
      builder: (context, child) => Opacity(
        opacity: curve.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, lift * (1 - curve.value)), child: child),
      ),
      child: Text(word, style: style),
    );
  }
}
