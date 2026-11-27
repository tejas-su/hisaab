import 'dart:ui' show PathMetric;

import 'package:flutter/widgets.dart';

/// Paints a 1.5dp dashed rounded-rectangle edge just inside its bounds: the mark of a place for
/// something rather than the thing, such as the *New* category tile and the *+ Name* chip.
class DashedEdgePainter extends CustomPainter {
  const DashedEdgePainter({required this.color, required this.radius});

  final Color color;

  /// The corner radius of the edge, from the radius tokens.
  final double radius;

  static const double _stroke = 1.5;
  static const double _dash = 5;
  static const double _gap = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    final Rect rect = (Offset.zero & size).deflate(_stroke / 2);
    final Path edge = Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    for (final PathMetric metric in edge.computeMetrics()) {
      for (double start = 0; start < metric.length; start += _dash + _gap) {
        canvas.drawPath(metric.extractPath(start, start + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedEdgePainter oldDelegate) => oldDelegate.color != color || oldDelegate.radius != radius;
}
