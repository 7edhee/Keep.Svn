import 'dart:math';

import 'package:flutter/material.dart';

/// Swiss-geometric artwork on the home cards (matches the original SVG art).
class CardArtwork extends StatelessWidget {
  const CardArtwork({super.key, required this.id, required this.accent});

  final String id;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 96,
      width: 240,
      child: CustomPaint(painter: _ArtPainter(id: id, accent: accent)),
    );
  }
}

class _ArtPainter extends CustomPainter {
  _ArtPainter({required this.id, required this.accent});

  final String id;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 240, size.height / 100);

    Color c(double opacity) => accent.withValues(alpha: opacity);

    switch (id) {
      case 'documents':
        _halfCircle(canvas, c(1), 52);
        _halfCircle(canvas, c(1), 98);
        canvas.drawCircle(const Offset(152, 50), 40, Paint()..color = c(1));
        break;
      case 'add':
        final line = Paint()
          ..color = c(0.22)
          ..strokeWidth = 2;
        for (final y in <double>[26, 50, 74]) {
          canvas.drawLine(Offset(20, y), Offset(220, y), line);
        }
        canvas.drawCircle(
          const Offset(120, 50),
          24,
          Paint()..color = c(0.12),
        );
        final plus = Paint()
          ..color = c(1)
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(120, 38), const Offset(120, 62), plus);
        canvas.drawLine(const Offset(108, 50), const Offset(132, 50), plus);
        break;
      case 'update':
        canvas.drawCircle(
          const Offset(90, 50),
          34,
          Paint()
            ..color = c(0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
        canvas.drawCircle(const Offset(150, 50), 34, Paint()..color = c(0.16));
        canvas.drawCircle(const Offset(120, 50), 14, Paint()..color = c(0.35));
        break;
      case 'customize':
        _rounded(canvas, c(0.24), 44, 20, 44, 24);
        _rounded(canvas, c(0.14), 98, 20, 98, 24);
        _rounded(canvas, c(0.14), 44, 54, 98, 24);
        _rounded(canvas, c(0.3), 152, 54, 44, 24);
        break;
      default:
        canvas.drawCircle(const Offset(84, 50), 28, Paint()..color = c(0.16));
        canvas.drawCircle(const Offset(120, 50), 28, Paint()..color = c(0.24));
        canvas.drawCircle(const Offset(156, 50), 28, Paint()..color = c(0.12));
        break;
    }
    canvas.restore();
  }

  void _halfCircle(Canvas canvas, Color color, double x) {
    final path = Path()
      ..moveTo(x, 10)
      ..arcTo(
        Rect.fromCircle(center: Offset(x, 50), radius: 40),
        -pi / 2,
        pi,
        false,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _rounded(
    Canvas canvas,
    Color color,
    double x,
    double y,
    double w,
    double h,
  ) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        const Radius.circular(12),
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _ArtPainter oldDelegate) =>
      oldDelegate.id != id || oldDelegate.accent != accent;
}
