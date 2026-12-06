import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/tokens.dart';

/// Hand-drawn onboarding scenes: a flat lavender block, thick charcoal brush
/// strokes and a few paper-white shapes. Every mark is a tapered brush path,
/// so the scene can draw itself stroke by stroke as [progress] runs 0 to 1.
enum Scene { quote, day, key }

class Illustration extends StatelessWidget {
  const Illustration({super.key, required this.scene, required this.progress});

  final Scene scene;

  /// 0 = blank block, 1 = every stroke drawn.
  final double progress;

  /// The block's shape is fixed so the drawings can be authored in unit space.
  static const double aspect = 1.4;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspect,
      child: CustomPaint(painter: _ScenePainter(_marks[scene]!, progress)),
    );
  }
}

const Color _ink = Color(0xFF2A2B29);
const Color _paper = Color(0xFFFDFFF7);
const Color _block = Color(0xFFB4ADEA);

abstract class _Mark {
  const _Mark(this.from, this.to);

  /// Window of the scene's progress in which this mark is drawn.
  final double from;
  final double to;

  double local(double t) => ((t - from) / (to - from)).clamp(0.0, 1.0);
}

class _Brush extends _Mark {
  const _Brush(this.points, {required this.width, required double from, required double to, this.color = _ink, this.seed = 0})
      : super(from, to);

  /// Points in unit space: x across the block width, y down its height.
  final List<Offset> points;

  /// Fraction of the block height.
  final double width;
  final Color color;
  final int seed;
}

class _Dot extends _Mark {
  const _Dot(this.center, this.radius, {required double from, required double to}) : super(from, to);

  final Offset center;
  final double radius;
}

/// A hand-drawn circle: not quite round and not quite closed, the way a brush
/// loops back past where it started.
List<Offset> _loop(Offset c, double r, {double start = -0.4, double sweep = 6.9, int seed = 0}) {
  final rand = math.Random(seed);
  return [
    for (var i = 0; i <= 18; i++)
      () {
        final a = start + sweep * i / 18;
        final rr = r * (1 + (rand.nextDouble() - 0.5) * 0.08);
        return Offset(c.dx + rr / Illustration.aspect * math.cos(a), c.dy + rr * math.sin(a));
      }(),
  ];
}

final Map<Scene, List<_Mark>> _marks = {
  // A hand reaching up for a quotation mark.
  Scene.quote: [
    const _Brush(
      [Offset(1.08, 0.58), Offset(0.93, 0.68), Offset(0.82, 0.86), Offset(0.64, 0.92), Offset(0.5, 0.86)],
      width: 0.055, from: 0, to: 0.38, seed: 1,
    ),
    const _Brush(
      [
        Offset(0.5, 0.86), Offset(0.48, 0.68), Offset(0.44, 0.6), Offset(0.4, 0.7), Offset(0.39, 0.84),
        Offset(0.36, 0.62), Offset(0.32, 0.56), Offset(0.29, 0.66), Offset(0.29, 0.84), Offset(0.26, 0.64),
        Offset(0.22, 0.6), Offset(0.19, 0.7), Offset(0.21, 0.88), Offset(0.32, 0.96), Offset(0.44, 0.93),
      ],
      width: 0.045, from: 0.3, to: 0.72, seed: 2,
    ),
    const _Dot(Offset(0.38, 0.38), 0.07, from: 0.62, to: 0.78),
    const _Brush([Offset(0.33, 0.37), Offset(0.34, 0.24), Offset(0.42, 0.15)], width: 0.055, from: 0.66, to: 0.82, color: _paper, seed: 3),
    const _Dot(Offset(0.56, 0.38), 0.07, from: 0.68, to: 0.84),
    const _Brush([Offset(0.51, 0.37), Offset(0.52, 0.24), Offset(0.6, 0.15)], width: 0.055, from: 0.72, to: 0.88, color: _paper, seed: 4),
    const _Brush([Offset(0.7, 0.26), Offset(0.75, 0.15)], width: 0.035, from: 0.84, to: 0.92, seed: 5),
    const _Brush([Offset(0.73, 0.32), Offset(0.84, 0.28)], width: 0.035, from: 0.88, to: 0.96, seed: 6),
    const _Brush([Offset(0.72, 0.39), Offset(0.81, 0.45)], width: 0.035, from: 0.92, to: 1, seed: 7),
  ],
  // The day as a hill line, the reminders as a constellation, one ringing.
  Scene.day: [
    const _Brush(
      [Offset(-0.05, 0.84), Offset(0.2, 0.76), Offset(0.42, 0.86), Offset(0.66, 0.74), Offset(0.86, 0.8), Offset(1.05, 0.72)],
      width: 0.05, from: 0, to: 0.36, seed: 8,
    ),
    const _Brush([Offset(0.18, 0.56), Offset(0.42, 0.34)], width: 0.022, from: 0.3, to: 0.46, color: _paper, seed: 9),
    const _Brush([Offset(0.42, 0.34), Offset(0.62, 0.54)], width: 0.022, from: 0.4, to: 0.56, color: _paper, seed: 10),
    const _Brush([Offset(0.62, 0.54), Offset(0.82, 0.34)], width: 0.022, from: 0.5, to: 0.66, color: _paper, seed: 11),
    const _Dot(Offset(0.18, 0.56), 0.045, from: 0.3, to: 0.42),
    const _Dot(Offset(0.42, 0.34), 0.065, from: 0.4, to: 0.52),
    const _Dot(Offset(0.62, 0.54), 0.045, from: 0.5, to: 0.62),
    const _Dot(Offset(0.82, 0.34), 0.045, from: 0.6, to: 0.72),
    _Brush(_loop(const Offset(0.42, 0.34), 0.14, seed: 12), width: 0.03, from: 0.66, to: 0.88, seed: 12),
    const _Brush([Offset(0.33, 0.12), Offset(0.3, 0.05)], width: 0.032, from: 0.86, to: 0.92, seed: 13),
    const _Brush([Offset(0.42, 0.1), Offset(0.42, 0.02)], width: 0.032, from: 0.9, to: 0.96, seed: 14),
    const _Brush([Offset(0.51, 0.12), Offset(0.54, 0.05)], width: 0.032, from: 0.94, to: 1, seed: 15),
  ],
  // A key with a lit bow.
  Scene.key: [
    _Brush(_loop(const Offset(0.3, 0.46), 0.22, start: 0.2, sweep: 6.6, seed: 16), width: 0.06, from: 0, to: 0.42, seed: 16),
    const _Brush(
      [Offset(0.45, 0.47), Offset(0.6, 0.49), Offset(0.74, 0.46), Offset(0.92, 0.48)],
      width: 0.055, from: 0.36, to: 0.62, seed: 17,
    ),
    const _Brush([Offset(0.74, 0.47), Offset(0.75, 0.64), Offset(0.81, 0.66)], width: 0.05, from: 0.6, to: 0.74, seed: 18),
    const _Brush([Offset(0.87, 0.48), Offset(0.87, 0.6)], width: 0.05, from: 0.68, to: 0.8, seed: 19),
    const _Dot(Offset(0.3, 0.46), 0.08, from: 0.72, to: 0.86),
    const _Dot(Offset(0.68, 0.2), 0.03, from: 0.82, to: 0.92),
    const _Dot(Offset(0.78, 0.13), 0.02, from: 0.86, to: 0.96),
    const _Dot(Offset(0.86, 0.24), 0.024, from: 0.9, to: 1),
  ],
};

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.marks, this.progress);

  final List<_Mark> marks;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final block = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(Space.radius));
    canvas.drawRRect(block, Paint()..color = _block);
    canvas.save();
    canvas.clipRRect(block);
    for (final mark in marks) {
      final t = mark.local(progress);
      if (t <= 0) continue;
      switch (mark) {
        case _Brush():
          _brush(canvas, size, mark, Curves.easeInOutCubic.transform(t));
        case _Dot():
          final r = mark.radius * size.height * Curves.easeOutBack.transform(t);
          canvas.drawCircle(Offset(mark.center.dx * size.width, mark.center.dy * size.height), math.max(0, r), Paint()..color = _paper);
      }
    }
    canvas.restore();
  }

  /// Fills the outline of a brush stroke drawn up to [t] of its length. The
  /// brush lands quickly, swells a little along the way and lifts into a
  /// long tail, which is what makes the line read as hand-made.
  void _brush(Canvas canvas, Size size, _Brush brush, double t) {
    final pts = _sample([for (final p in brush.points) Offset(p.dx * size.width, p.dy * size.height)]);
    final lengths = <double>[0];
    for (var i = 1; i < pts.length; i++) {
      lengths.add(lengths.last + (pts[i] - pts[i - 1]).distance);
    }
    final total = lengths.last;
    if (total == 0) return;
    final visible = total * t;
    final width = brush.width * size.height;
    final left = <Offset>[];
    final right = <Offset>[];
    var head = pts.first;
    var headHalf = 0.0;
    for (var i = 0; i < pts.length; i++) {
      var p = pts[i];
      var s = lengths[i];
      if (s > visible) {
        final f = (visible - lengths[i - 1]) / (s - lengths[i - 1]);
        p = Offset.lerp(pts[i - 1], p, f)!;
        s = visible;
      }
      final a = pts[math.max(0, i - 1)];
      final b = pts[math.min(pts.length - 1, i + 1)];
      final d = b - a;
      final len = d.distance == 0 ? 1.0 : d.distance;
      final normal = Offset(-d.dy / len, d.dx / len);
      final u = s / total;
      final taper = math.pow(math.min(1.0, math.min(u / 0.08, (1 - u) / 0.28)).clamp(0.12, 1.0), 0.75).toDouble();
      final wobble = 1 + 0.12 * math.sin(u * 11 + brush.seed * 1.7);
      final half = width / 2 * taper * wobble;
      left.add(p + normal * half);
      right.add(p - normal * half);
      head = p;
      headHalf = half;
      if (s >= visible) break;
    }
    final path = Path()..addPolygon([...left, ...right.reversed], true);
    final paint = Paint()
      ..color = brush.color
      ..isAntiAlias = true;
    canvas.drawPath(path, paint);
    // A round tip while the stroke is still travelling, like a loaded brush.
    if (t < 1) canvas.drawCircle(head, headHalf, paint);
  }

  /// Catmull-Rom through the authored points, so a handful of points makes a
  /// smooth, slightly loose line.
  static List<Offset> _sample(List<Offset> p) {
    if (p.length < 3) {
      return [for (var i = 0; i <= 12; i++) Offset.lerp(p.first, p.last, i / 12)!];
    }
    final out = <Offset>[];
    for (var i = 0; i < p.length - 1; i++) {
      final p0 = p[math.max(0, i - 1)];
      final p1 = p[i];
      final p2 = p[i + 1];
      final p3 = p[math.min(p.length - 1, i + 2)];
      for (var j = 0; j < 14; j++) {
        final t = j / 14;
        final t2 = t * t;
        final t3 = t2 * t;
        out.add((p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 + (p1 * 3 - p0 - p2 * 3 + p3) * t3) * 0.5);
      }
    }
    out.add(p.last);
    return out;
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.progress != progress || old.marks != marks;
}
