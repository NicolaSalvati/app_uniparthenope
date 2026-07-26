import 'package:flutter/material.dart';

/// Skyline stilizzata usata come filigrana nell'hero delle schermate
/// principali. Ricalca il path SVG del mockup (`.hero-skyline`).
class SkylinePainter extends CustomPainter {
  final Color color;
  final double opacity;

  const SkylinePainter({
    this.color = Colors.white,
    this.opacity = 0.10,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final sx = size.width / 390;
    final sy = size.height / 100;
    Offset p(double x, double y) => Offset(x * sx, y * sy);

    final path = Path()
      ..moveTo(p(0, 100).dx, p(0, 100).dy)
      ..lineTo(p(0, 60).dx, p(0, 60).dy)
      ..lineTo(p(20, 60).dx, p(20, 60).dy)
      ..lineTo(p(20, 44).dx, p(20, 44).dy)
      ..lineTo(p(40, 44).dx, p(40, 44).dy)
      ..lineTo(p(40, 60).dx, p(40, 60).dy)
      ..lineTo(p(60, 60).dx, p(60, 60).dy)
      ..lineTo(p(60, 26).dx, p(60, 26).dy)
      ..lineTo(p(62, 26).dx, p(62, 26).dy)
      ..lineTo(p(62, 60).dx, p(62, 60).dy)
      ..lineTo(p(90, 60).dx, p(90, 60).dy)
      ..lineTo(p(90, 75).dx, p(90, 75).dy)
      ..lineTo(p(120, 75).dx, p(120, 75).dy)
      ..lineTo(p(120, 35).dx, p(120, 35).dy)
      ..lineTo(p(150, 35).dx, p(150, 35).dy)
      ..lineTo(p(150, 75).dx, p(150, 75).dy)
      ..lineTo(p(180, 75).dx, p(180, 75).dy)
      ..lineTo(p(180, 50).dx, p(180, 50).dy)
      ..lineTo(p(182, 50).dx, p(182, 50).dy)
      ..lineTo(p(182, 75).dx, p(182, 75).dy)
      ..lineTo(p(210, 75).dx, p(210, 75).dy)
      ..lineTo(p(210, 16).dx, p(210, 16).dy)
      ..lineTo(p(212, 16).dx, p(212, 16).dy)
      ..lineTo(p(212, 75).dx, p(212, 75).dy)
      ..lineTo(p(250, 75).dx, p(250, 75).dy)
      ..lineTo(p(250, 60).dx, p(250, 60).dy)
      ..lineTo(p(280, 60).dx, p(280, 60).dy)
      ..lineTo(p(280, 38).dx, p(280, 38).dy)
      ..lineTo(p(310, 38).dx, p(310, 38).dy)
      ..lineTo(p(310, 60).dx, p(310, 60).dy)
      ..lineTo(p(340, 60).dx, p(340, 60).dy)
      ..lineTo(p(340, 71).dx, p(340, 71).dy)
      ..lineTo(p(370, 71).dx, p(370, 71).dy)
      ..lineTo(p(370, 45).dx, p(370, 45).dy)
      ..lineTo(p(390, 45).dx, p(390, 45).dy)
      ..lineTo(p(390, 100).dx, p(390, 100).dy)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant SkylinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.opacity != opacity;
}
