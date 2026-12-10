import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:te_widgets/te_widgets.dart';

/// A map pane while its data loads: a faint street map (a rotated street grid, arterial roads, a river), one planned route with its stops
/// and a few vehicles, gently pulsing, with the map's own controls as placeholders. It reads as "the map is coming" rather than a grey slab,
/// and takes the map's size so nothing moves when the real one replaces it. Drawn, not an image: it follows the theme and any pane size.
class TMapSkeleton extends StatefulWidget {
  const TMapSkeleton({super.key, this.semanticLabel = 'Loading the map'});

  /// What a screen reader announces while the map loads.
  final String semanticLabel;

  @override
  State<TMapSkeleton> createState() => _TMapSkeletonState();
}

class _TMapSkeletonState extends State<TMapSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: widget.semanticLabel,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) => CustomPaint(
                painter: _MapSketchPainter(
                  ink: colors.onSurface,
                  route: colors.primary,
                  strength: 0.6 + 0.4 * Curves.easeInOut.transform(_pulse.value),
                ),
              ),
            ),
            // The map's own controls, where the real ones appear.
            const Positioned(
              top: 10,
              right: 10,
              child: Row(
                spacing: 6,
                children: [TSkeleton.rect(width: 82, height: 28), TSkeleton.rect(width: 72, height: 28)],
              ),
            ),
            const Positioned(top: 10, left: 10, child: TSkeleton.rect(width: 96, height: 28)),
            const Positioned(right: 10, bottom: 10, child: TSkeleton.circle(size: 40)),
          ],
        ),
      ),
    );
  }
}

/// A fixed, made-up street map in unit coordinates, scaled to the pane.
class _MapSketchPainter extends CustomPainter {
  _MapSketchPainter({required this.ink, required this.route, required this.strength});

  final Color ink;
  final Color route;

  /// 0.6–1.0: the pulse, applied to every alpha.
  final double strength;

  Color _a(Color c, int alpha) => c.withAlpha((alpha * strength).round());

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    Offset p(double x, double y) => Offset(x * size.width, y * size.height);

    // Minor streets: a grid turned a little, like suburbs off the arterials.
    final minor = Paint()
      ..color = _a(ink, 24)
      ..strokeWidth = 1;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.21);
    final reach = size.longestSide;
    for (double d = -reach; d <= reach; d += 34) {
      canvas.drawLine(Offset(d, -reach), Offset(d, reach), minor);
      canvas.drawLine(Offset(-reach, d * 1.15), Offset(reach, d * 1.15), minor);
    }
    canvas.restore();

    // A river across the map.
    final river = Path()
      ..moveTo(-0.02 * size.width, 0.62 * size.height)
      ..cubicTo(
        0.18 * size.width,
        0.48 * size.height,
        0.3 * size.width,
        0.78 * size.height,
        0.5 * size.width,
        0.6 * size.height,
      )
      ..cubicTo(
        0.66 * size.width,
        0.46 * size.height,
        0.8 * size.width,
        0.52 * size.height,
        1.02 * size.width,
        0.34 * size.height,
      );
    canvas.drawPath(
      river,
      Paint()
        ..color = _a(ink, 26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(10, size.shortestSide * 0.025)
        ..strokeCap = StrokeCap.round,
    );

    // Arterial roads.
    final arterial = Paint()
      ..color = _a(ink, 60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final road in const [
      [0.0, 0.18, 0.35, 0.26, 0.62, 0.14, 1.0, 0.22],
      [0.08, 1.0, 0.2, 0.6, 0.3, 0.3, 0.42, 0.0],
      [0.55, 1.0, 0.6, 0.7, 0.72, 0.4, 0.86, 0.0],
      [0.0, 0.86, 0.3, 0.9, 0.7, 0.8, 1.0, 0.88],
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(p(road[0], road[1]).dx, p(road[0], road[1]).dy)
          ..cubicTo(
            p(road[2], road[3]).dx,
            p(road[2], road[3]).dy,
            p(road[4], road[5]).dx,
            p(road[4], road[5]).dy,
            p(road[6], road[7]).dx,
            p(road[6], road[7]).dy,
          ),
        arterial,
      );
    }

    // One planned route with its stops.
    const stops = [(0.22, 0.34), (0.36, 0.46), (0.47, 0.4), (0.58, 0.55), (0.7, 0.47)];
    final routePath = Path()..moveTo(p(stops.first.$1, stops.first.$2).dx, p(stops.first.$1, stops.first.$2).dy);
    for (final s in stops.skip(1)) {
      routePath.lineTo(p(s.$1, s.$2).dx, p(s.$1, s.$2).dy);
    }
    canvas.drawPath(
      routePath,
      Paint()
        ..color = _a(route, 75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    for (final s in stops) {
      canvas.drawCircle(p(s.$1, s.$2), 7, Paint()..color = _a(route, 120));
      canvas.drawCircle(p(s.$1, s.$2), 3, Paint()..color = _a(ink, 90));
    }

    // Vehicles: a ring and a dot.
    for (final v in const [(0.14, 0.7), (0.8, 0.28), (0.62, 0.78), (0.4, 0.2)]) {
      canvas.drawCircle(p(v.$1, v.$2), 11, Paint()..color = _a(ink, 36));
      canvas.drawCircle(p(v.$1, v.$2), 5, Paint()..color = _a(ink, 80));
    }
  }

  @override
  bool shouldRepaint(_MapSketchPainter old) => old.strength != strength || old.ink != ink || old.route != route;
}
