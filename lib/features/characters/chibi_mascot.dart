// Shared 2D chibi character artwork for StarJoy.
// Keep the same proportions, palette, and facial language across app surfaces.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

enum ChibiKind { girl, boy, star }

class ChibiMascot extends StatelessWidget {
  const ChibiMascot({
    this.kind = ChibiKind.girl,
    this.size = 112,
    super.key,
  });

  final ChibiKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.12,
      child: CustomPaint(painter: _ChibiPainter(kind)),
    );
  }
}

class _ChibiPainter extends CustomPainter {
  const _ChibiPainter(this.kind);
  final ChibiKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 120;
    canvas.save();
    canvas.scale(scale);
    if (kind == ChibiKind.star) {
      _paintStar(canvas);
    } else {
      _paintPerson(canvas, kind == ChibiKind.girl);
    }
    canvas.restore();
  }

  void _paintPerson(Canvas canvas, bool girl) {
    final skin = const Color(0xFFFFD9C8);
    final outline = const Color(0xFF493B69);
    final hair = girl ? const Color(0xFF573B83) : const Color(0xFF344A79);
    final outfit = girl ? const Color(0xFFFF91BD) : const Color(0xFF79B8F4);

    // Soft ground shadow and small body: intentionally flat 2D illustration.
    canvas.drawOval(Rect.fromLTWH(25, 101, 70, 12),
        Paint()..color = const Color(0x223D2C69));
    final body = Paint()..color = outfit;
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(35, 72, 50, 40),
          const Radius.circular(19)),
      body,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(23, 82, 18, 27),
          const Radius.circular(9)),
      Paint()..color = skin,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(79, 82, 18, 27),
          const Radius.circular(9)),
      Paint()..color = skin,
    );

    // Hair silhouette behind the head.
    canvas.drawOval(const Rect.fromLTWH(20, 7, 80, 78), Paint()..color = hair);
    canvas.drawOval(const Rect.fromLTWH(25, 12, 70, 66), Paint()..color = skin);

    // Fringe, with distinct but matching boy/girl silhouettes.
    final fringe = Path()
      ..moveTo(25, 43)
      ..quadraticBezierTo(22, 12, 54, 13)
      ..quadraticBezierTo(82, 5, 96, 31)
      ..quadraticBezierTo(81, 24, 70, 34)
      ..quadraticBezierTo(57, 25, 47, 39)
      ..quadraticBezierTo(37, 34, 25, 43)
      ..close();
    canvas.drawPath(fringe, Paint()..color = hair);
    if (girl) {
      canvas.drawOval(const Rect.fromLTWH(82, 12, 22, 16),
          Paint()..color = const Color(0xFFFF78B2));
      canvas.drawOval(const Rect.fromLTWH(87, 14, 12, 11),
          Paint()..color = const Color(0xFFFFC5DC));
    } else {
      final sparkle = Path()
        ..moveTo(89, 14)
        ..lineTo(94, 23)
        ..lineTo(104, 25)
        ..lineTo(95, 31)
        ..lineTo(94, 41)
        ..lineTo(88, 32)
        ..lineTo(78, 30)
        ..lineTo(87, 24)
        ..close();
      canvas.drawPath(sparkle, Paint()..color = const Color(0xFFFFD66E));
    }

    // Face and expression.
    final eye = Paint()..color = outline;
    canvas.drawOval(const Rect.fromLTWH(43, 47, 7, 11), eye);
    canvas.drawOval(const Rect.fromLTWH(70, 47, 7, 11), eye);
    canvas.drawCircle(const Offset(46, 50), 1.7, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(73, 50), 1.7, Paint()..color = Colors.white);
    final blush = Paint()..color = const Color(0x66F0789D);
    canvas.drawOval(const Rect.fromLTWH(32, 58, 14, 7), blush);
    canvas.drawOval(const Rect.fromLTWH(74, 58, 14, 7), blush);
    final smile = Path()
      ..moveTo(55, 62)
      ..quadraticBezierTo(60, 68, 66, 62);
    canvas.drawPath(
      smile,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // Collar and a tiny star badge.
    final collar = Path()
      ..moveTo(48, 75)
      ..lineTo(60, 84)
      ..lineTo(72, 75);
    canvas.drawPath(
      collar,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    _drawSmallStar(canvas, const Offset(60, 96), 5,
        const Color(0xFFFFD66E));
  }

  void _paintStar(Canvas canvas) {
    final glow = Paint()..color = const Color(0x33A88BFF);
    canvas.drawCircle(const Offset(60, 58), 48, glow);
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -1.5708 + i * 3.1415926 / 5;
      final radius = i.isEven ? 39.0 : 18.0;
      final point = Offset(60 + radius * _cos(angle), 55 + radius * _sin(angle));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFD66E));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF7657D5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawOval(const Rect.fromLTWH(46, 49, 5, 8),
        Paint()..color = const Color(0xFF493B69));
    canvas.drawOval(const Rect.fromLTWH(68, 49, 5, 8),
        Paint()..color = const Color(0xFF493B69));
    final smile = Path()
      ..moveTo(54, 64)
      ..quadraticBezierTo(60, 70, 66, 64);
    canvas.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF493B69)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawSmallStar(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -1.5708 + i * 3.1415926 / 5;
      final r = i.isEven ? radius : radius * .48;
      final p = Offset(center.dx + r * _cos(angle), center.dy + r * _sin(angle));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  double _cos(double value) => _trig(value, true);
  double _sin(double value) => _trig(value, false);
  double _trig(double value, bool cosine) {
    return cosine ? _cosValue(value) : _sinValue(value);
  }

  double _cosValue(double value) => math.cos(value);
  double _sinValue(double value) => math.sin(value);

  @override
  bool shouldRepaint(covariant _ChibiPainter oldDelegate) =>
      oldDelegate.kind != kind;
}

