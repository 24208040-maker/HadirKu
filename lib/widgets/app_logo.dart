import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final bool showCircleBorder;

  const AppLogo({
    super.key,
    this.size = 110.0,
    this.showCircleBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _HadirKuLogoPainter(showCircleBorder: showCircleBorder),
    );
  }
}

class _HadirKuLogoPainter extends CustomPainter {
  final bool showCircleBorder;

  _HadirKuLogoPainter({this.showCircleBorder = true});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final strokeW = w * 0.024;

    final darkPaint = Paint()
      ..color = const Color(0xFF2C2C2C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bluePaint = Paint()
      ..color = const Color(0xFF3862A8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final blueFillPaint = Paint()
      ..color = const Color(0xFF3862A8)
      ..style = PaintingStyle.fill;

    final darkFillPaint = Paint()
      ..color = const Color(0xFF2C2C2C)
      ..style = PaintingStyle.fill;

    final whiteFillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // 1. Outer Circle
    if (showCircleBorder) {
      canvas.drawCircle(
        Offset(w / 2, h / 2),
        (w / 2) - (strokeW / 2),
        darkPaint,
      );
    }

    // 2. Graduation Cap (Toga) at top
    final capPath = Path();
    capPath.moveTo(w * 0.61, h * 0.13); // Top point
    capPath.lineTo(w * 0.81, h * 0.22); // Right point
    capPath.lineTo(w * 0.61, h * 0.30); // Bottom point
    capPath.lineTo(w * 0.41, h * 0.22); // Left point
    capPath.close();
    canvas.drawPath(capPath, bluePaint);

    // Inner line inside top cap
    canvas.drawLine(
      Offset(w * 0.41, h * 0.22),
      Offset(w * 0.61, h * 0.20),
      bluePaint,
    );
    canvas.drawCircle(Offset(w * 0.61, h * 0.20), strokeW * 0.8, blueFillPaint);

    // Tassel hanging down on left
    final tasselPath = Path();
    tasselPath.moveTo(w * 0.46, h * 0.245);
    tasselPath.lineTo(w * 0.46, h * 0.32);
    canvas.drawPath(tasselPath, bluePaint);
    canvas.drawCircle(Offset(w * 0.46, h * 0.32), strokeW * 0.9, blueFillPaint);

    final fringePath = Path();
    fringePath.moveTo(w * 0.44, h * 0.38);
    fringePath.lineTo(w * 0.48, h * 0.38);
    fringePath.lineTo(w * 0.46, h * 0.33);
    fringePath.close();
    canvas.drawPath(fringePath, bluePaint);

    // Cap base band under diamond
    final capBase = Path();
    capBase.moveTo(w * 0.49, h * 0.26);
    capBase.quadraticBezierTo(
      w * 0.61, h * 0.31,
      w * 0.73, h * 0.26,
    );
    capBase.lineTo(w * 0.72, h * 0.30);
    capBase.quadraticBezierTo(
      w * 0.61, h * 0.35,
      w * 0.50, h * 0.30,
    );
    capBase.close();
    canvas.drawPath(capBase, bluePaint);

    // 3. Smartphone Body
    final phoneRect = RRect.fromLTRBR(
      w * 0.49,
      h * 0.30,
      w * 0.73,
      h * 0.75,
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(phoneRect, whiteFillPaint);
    canvas.drawRRect(phoneRect, bluePaint);

    // Phone screen dividers
    canvas.drawLine(
      Offset(w * 0.51, h * 0.35),
      Offset(w * 0.71, h * 0.35),
      bluePaint,
    );
    canvas.drawLine(
      Offset(w * 0.51, h * 0.70),
      Offset(w * 0.71, h * 0.70),
      bluePaint,
    );

    // 4. Hand Holding Phone
    // Sleeve Cuff (Bottom left)
    final sleevePath = Path();
    sleevePath.moveTo(w * 0.30, h * 0.66);
    sleevePath.lineTo(w * 0.21, h * 0.72);
    sleevePath.lineTo(w * 0.35, h * 0.92);
    sleevePath.lineTo(w * 0.44, h * 0.86);
    sleevePath.close();
    canvas.drawPath(sleevePath, bluePaint);

    // Hand & Thumb
    final handPath = Path();
    handPath.moveTo(w * 0.30, h * 0.66);
    handPath.cubicTo(
      w * 0.44, h * 0.55,
      w * 0.40, h * 0.42,
      w * 0.48, h * 0.39,
    );
    handPath.cubicTo(
      w * 0.50, h * 0.43,
      w * 0.46, h * 0.50,
      w * 0.49, h * 0.56,
    );
    handPath.cubicTo(
      w * 0.48, h * 0.68,
      w * 0.46, h * 0.76,
      w * 0.44, h * 0.86,
    );
    canvas.drawPath(handPath, bluePaint);

    // Fingers on right
    final finger1 = Path();
    finger1.moveTo(w * 0.73, h * 0.41);
    finger1.arcToPoint(
      Offset(w * 0.73, h * 0.47),
      radius: Radius.circular(w * 0.04),
      clockwise: true,
    );
    canvas.drawPath(finger1, bluePaint);

    final finger2 = Path();
    finger2.moveTo(w * 0.73, h * 0.54);
    finger2.arcToPoint(
      Offset(w * 0.73, h * 0.60),
      radius: Radius.circular(w * 0.04),
      clockwise: true,
    );
    canvas.drawPath(finger2, bluePaint);

    final finger3 = Path();
    finger3.moveTo(w * 0.73, h * 0.62);
    finger3.arcToPoint(
      Offset(w * 0.73, h * 0.68),
      radius: Radius.circular(w * 0.04),
      clockwise: true,
    );
    canvas.drawPath(finger3, bluePaint);

    // 5. QR Code & Scanner brackets
    final qrBoxLeft = w * 0.53;
    final qrBoxRight = w * 0.69;
    final qrBoxTop = h * 0.41;
    final qrBoxBottom = h * 0.58;
    final bLen = w * 0.035;

    final bracketPaint = Paint()
      ..color = const Color(0xFF2C2C2C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW * 0.9
      ..strokeCap = StrokeCap.round;

    // Corner brackets
    canvas.drawLine(Offset(qrBoxLeft, qrBoxTop + bLen), Offset(qrBoxLeft, qrBoxTop), bracketPaint);
    canvas.drawLine(Offset(qrBoxLeft, qrBoxTop), Offset(qrBoxLeft + bLen, qrBoxTop), bracketPaint);

    canvas.drawLine(Offset(qrBoxRight - bLen, qrBoxTop), Offset(qrBoxRight, qrBoxTop), bracketPaint);
    canvas.drawLine(Offset(qrBoxRight, qrBoxTop), Offset(qrBoxRight, qrBoxTop + bLen), bracketPaint);

    canvas.drawLine(Offset(qrBoxLeft, qrBoxBottom - bLen), Offset(qrBoxLeft, qrBoxBottom), bracketPaint);
    canvas.drawLine(Offset(qrBoxLeft, qrBoxBottom), Offset(qrBoxLeft + bLen, qrBoxBottom), bracketPaint);

    canvas.drawLine(Offset(qrBoxRight - bLen, qrBoxBottom), Offset(qrBoxRight, qrBoxBottom), bracketPaint);
    canvas.drawLine(Offset(qrBoxRight, qrBoxBottom), Offset(qrBoxRight, qrBoxBottom - bLen), bracketPaint);

    // QR Finder patterns
    final qrSize = (qrBoxRight - qrBoxLeft - strokeW);
    final moduleSize = qrSize / 5;
    final startX = qrBoxLeft + (strokeW / 2);
    final startY = qrBoxTop + (strokeW / 2);

    void drawFinder(double x, double y) {
      canvas.drawRect(
        Rect.fromLTWH(x, y, moduleSize * 1.8, moduleSize * 1.8),
        darkPaint..strokeWidth = strokeW * 0.7,
      );
      canvas.drawRect(
        Rect.fromLTWH(x + moduleSize * 0.5, y + moduleSize * 0.5, moduleSize * 0.8, moduleSize * 0.8),
        darkFillPaint,
      );
    }

    drawFinder(startX, startY);
    drawFinder(startX + moduleSize * 3.2, startY);
    drawFinder(startX, startY + moduleSize * 3.2);

    canvas.drawRect(Rect.fromLTWH(startX + moduleSize * 2.2, startY + moduleSize * 2.0, moduleSize * 0.8, moduleSize * 0.8), darkFillPaint);
    canvas.drawRect(Rect.fromLTWH(startX + moduleSize * 3.2, startY + moduleSize * 3.2, moduleSize * 0.8, moduleSize * 1.8), darkFillPaint);
    canvas.drawRect(Rect.fromLTWH(startX + moduleSize * 2.0, startY + moduleSize * 3.8, moduleSize * 0.8, moduleSize * 0.8), darkFillPaint);

    // 6. "HadirKu" text on phone screen
    final textPainter = TextPainter(
      text: TextSpan(
        text: 'HadirKu',
        style: TextStyle(
          color: const Color(0xFF2C2C2C),
          fontSize: w * 0.075,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset((w * 0.61) - (textPainter.width / 2), h * 0.61),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
