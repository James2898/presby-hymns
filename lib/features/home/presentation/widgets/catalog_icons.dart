import 'package:flutter/material.dart';

enum CatalogIconKind { hymnal, readings, catechism, confession }

/// Crisp 24x24 vector icons matching the four HomeScreen catalog cards.
class CatalogIcon extends StatelessWidget {
  final CatalogIconKind kind;
  final Color color;
  final double size;

  const CatalogIcon({
    super.key,
    required this.kind,
    required this.color,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _CatalogIconPainter(kind: kind, color: color),
        ),
      ),
    );
  }
}

class _CatalogIconPainter extends CustomPainter {
  final CatalogIconKind kind;
  final Color color;

  const _CatalogIconPainter({required this.kind, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;
    canvas.save();
    canvas.scale(sx, sy);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.85
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (kind) {
      case CatalogIconKind.hymnal:
        _paintHymnal(canvas, stroke);
      case CatalogIconKind.readings:
        _paintReadings(canvas, stroke);
      case CatalogIconKind.catechism:
        _paintCatechism(canvas, stroke, fill);
      case CatalogIconKind.confession:
        _paintConfession(canvas, stroke);
    }

    canvas.restore();
  }

  // Book with beamed eighth notes on the cover (svg 2).
  void _paintHymnal(Canvas canvas, Paint stroke) {
    final book = Path()
      ..moveTo(4.5, 19.5)
      ..lineTo(4.5, 4.5)
      ..arcToPoint(
        const Offset(6.5, 2.5),
        radius: const Radius.circular(2),
      )
      ..lineTo(19.5, 2.5)
      ..lineTo(19.5, 21.5)
      ..lineTo(6.5, 21.5)
      ..arcToPoint(
        const Offset(4.5, 19.5),
        radius: const Radius.circular(2),
      );
    canvas.drawPath(book, stroke);

    // Bottom page edge curve
    final bottomEdge = Path()
      ..moveTo(4.5, 19.5)
      ..arcToPoint(
        const Offset(6.5, 17.5),
        radius: const Radius.circular(2),
      )
      ..lineTo(19.5, 17.5);
    canvas.drawPath(bottomEdge, stroke);

    // Beamed eighth notes inside cover
    final noteStems = Path()
      ..moveTo(10.8, 12.8)
      ..lineTo(10.8, 7.2)
      ..lineTo(15.8, 6.2)
      ..lineTo(15.8, 11.8);
    canvas.drawPath(noteStems, stroke);
    canvas.drawCircle(const Offset(9.5, 13.0), 1.35, stroke);
    canvas.drawCircle(const Offset(14.5, 12.0), 1.35, stroke);
  }

  // Speaker behind a pulpit with a cross on the front (svg 1).
  void _paintReadings(Canvas canvas, Paint stroke) {
    // Speaker head
    canvas.drawCircle(const Offset(12, 4.4), 2.3, stroke);

    // Shoulders & arms resting at pulpit sides
    final shoulders = Path()
      ..moveTo(5.6, 15.2)
      ..lineTo(5.6, 11.6)
      ..cubicTo(5.6, 9.4, 7.4, 8.2, 9.5, 8.2)
      ..lineTo(14.5, 8.2)
      ..cubicTo(16.6, 8.2, 18.4, 9.4, 18.4, 11.6)
      ..lineTo(18.4, 15.2);
    canvas.drawPath(shoulders, stroke);

    // Pulpit desk & front panel
    canvas.drawLine(const Offset(6.5, 10.6), const Offset(17.5, 10.6), stroke);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(7.2, 10.6, 16.8, 21.0),
        const Radius.circular(1.0),
      ),
      stroke,
    );

    // Cross on pulpit front
    canvas.drawLine(const Offset(12, 13.0), const Offset(12, 18.6), stroke);
    canvas.drawLine(const Offset(10.0, 15.0), const Offset(14.0, 15.0), stroke);
  }

  // Two overlapping Q&A speech bubbles with "?" in the front bubble (gemini svg).
  void _paintCatechism(Canvas canvas, Paint stroke, Paint fill) {
    // Front speech bubble (top-left)
    final front = Path()
      ..moveTo(3.0, 5.2)
      ..arcToPoint(const Offset(5.0, 3.2), radius: const Radius.circular(2))
      ..lineTo(13.5, 3.2)
      ..arcToPoint(const Offset(15.5, 5.2), radius: const Radius.circular(2))
      ..lineTo(15.5, 11.6)
      ..arcToPoint(const Offset(13.5, 13.6), radius: const Radius.circular(2))
      ..lineTo(7.4, 13.6)
      ..lineTo(3.0, 16.6)
      ..close();
    canvas.drawPath(front, stroke);

    // Question mark inside front bubble
    final qMark = Path()
      ..moveTo(7.8, 6.7)
      ..cubicTo(7.8, 5.5, 10.7, 5.5, 10.7, 7.0)
      ..cubicTo(10.7, 8.1, 9.2, 8.3, 9.2, 9.4);
    canvas.drawPath(qMark, stroke);
    canvas.drawCircle(const Offset(9.2, 11.4), 0.9, fill);

    // Back speech bubble (bottom-right)
    final back = Path()
      ..moveTo(15.6, 8.8)
      ..lineTo(19.0, 8.8)
      ..arcToPoint(const Offset(21.0, 10.8), radius: const Radius.circular(2))
      ..lineTo(21.0, 20.6)
      ..lineTo(17.2, 17.8)
      ..lineTo(10.8, 17.8)
      ..arcToPoint(const Offset(8.8, 15.8), radius: const Radius.circular(2))
      ..lineTo(8.8, 13.8);
    canvas.drawPath(back, stroke);
  }

  // Rolled parchment scroll with text lines (svg 3).
  void _paintConfession(Canvas canvas, Paint stroke) {
    // Top-left curl
    final topCurl = Path()
      ..moveTo(5.8, 8.5)
      ..lineTo(4.2, 8.5)
      ..arcToPoint(
        const Offset(2.8, 7.1),
        radius: const Radius.circular(1.4),
      )
      ..lineTo(2.8, 5.0)
      ..arcToPoint(
        const Offset(5.2, 2.8),
        radius: const Radius.circular(2.2),
      )
      ..lineTo(15.8, 2.8)
      ..arcToPoint(
        const Offset(18.0, 5.0),
        radius: const Radius.circular(2.2),
      )
      ..lineTo(18.0, 16.5);
    canvas.drawPath(topCurl, stroke);

    // Main parchment left edge down to bottom curl
    final leftEdge = Path()
      ..moveTo(5.8, 5.0)
      ..lineTo(5.8, 18.6)
      ..arcToPoint(
        const Offset(8.0, 20.8),
        radius: const Radius.circular(2.2),
        clockwise: false,
      );
    canvas.drawPath(leftEdge, stroke);

    // Bottom rolled cylinder
    final bottomRoll = Path()
      ..moveTo(8.0, 20.8)
      ..lineTo(19.0, 20.8)
      ..arcToPoint(
        const Offset(21.2, 18.6),
        radius: const Radius.circular(2.2),
        clockwise: false,
      )
      ..lineTo(21.2, 16.5)
      ..lineTo(10.2, 16.5)
      ..lineTo(10.2, 18.6)
      ..arcToPoint(
        const Offset(8.0, 20.8),
        radius: const Radius.circular(2.2),
      );
    canvas.drawPath(bottomRoll, stroke);

    // Three text lines on scroll
    canvas.drawLine(const Offset(9.2, 7.2), const Offset(14.8, 7.2), stroke);
    canvas.drawLine(const Offset(9.2, 10.4), const Offset(14.8, 10.4), stroke);
    canvas.drawLine(const Offset(9.2, 13.6), const Offset(12.2, 13.6), stroke);
  }

  @override
  bool shouldRepaint(covariant _CatalogIconPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}
