import 'package:material_ui/material_ui.dart';

import '../../core/constants/weather_codes.dart';

/// Widget ilustrasi cuaca 3D-glowing sesuai desain Figma tanpa aset eksternal
class WeatherArtIcon extends StatelessWidget {
  final WeatherCategory category;
  final int? weatherCode;
  final double size;
  final bool enableGlow;

  const WeatherArtIcon({
    super.key,
    required this.category,
    this.weatherCode,
    this.size = 48,
    this.enableGlow = true,
  });

  factory WeatherArtIcon.fromCode({
    Key? key,
    required int weatherCode,
    DateTime? timeLocal,
    double size = 48,
    bool enableGlow = true,
  }) {
    return WeatherArtIcon(
      key: key,
      category: WeatherCodeMapper.getCategory(
        weatherCode,
        timeLocal ?? DateTime.now(),
      ),
      weatherCode: weatherCode,
      size: size,
      enableGlow: enableGlow,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _WeatherArtPainter(
          category: category,
          weatherCode: weatherCode,
          enableGlow: enableGlow,
        ),
      ),
    );
  }
}

class _WeatherArtPainter extends CustomPainter {
  final WeatherCategory category;
  final int? weatherCode;
  final bool enableGlow;

  _WeatherArtPainter({
    required this.category,
    required this.weatherCode,
    required this.enableGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final isPartlyCloudy = weatherCode == 1 || weatherCode == 2;

    switch (category) {
      case WeatherCategory.clearDay:
        _drawSun(canvas, Offset(w * 0.5, h * 0.5), w * 0.34);
      case WeatherCategory.night:
        if (isPartlyCloudy) {
          _drawCrescentMoon(canvas, Offset(w * 0.62, h * 0.38), w * 0.24);
          _drawCloud(
            canvas,
            Offset(w * 0.44, h * 0.60),
            w * 0.64,
            isDarkCloud: true,
          );
        } else {
          _drawCrescentMoon(canvas, Offset(w * 0.52, h * 0.5), w * 0.34);
        }
      case WeatherCategory.cloudy:
        if (isPartlyCloudy) {
          _drawSun(canvas, Offset(w * 0.62, h * 0.38), w * 0.25);
          _drawCloud(
            canvas,
            Offset(w * 0.44, h * 0.60),
            w * 0.64,
            isDarkCloud: false,
          );
        } else {
          _drawCloud(
            canvas,
            Offset(w * 0.54, h * 0.44),
            w * 0.52,
            isDarkCloud: true,
          );
          _drawCloud(
            canvas,
            Offset(w * 0.45, h * 0.58),
            w * 0.68,
            isDarkCloud: false,
          );
        }
      case WeatherCategory.hazeFog:
        _drawCloud(
          canvas,
          Offset(w * 0.50, h * 0.45),
          w * 0.62,
          isDarkCloud: false,
        );
        _drawMistLines(canvas, w, h);
      case WeatherCategory.rain:
        _drawCloud(
          canvas,
          Offset(w * 0.50, h * 0.43),
          w * 0.68,
          isDarkCloud: false,
        );
        _drawRainDrops(canvas, w, h);
      case WeatherCategory.thunderstorm:
        _drawCloud(
          canvas,
          Offset(w * 0.50, h * 0.42),
          w * 0.70,
          isDarkCloud: true,
        );
        _drawLightning(canvas, w, h);
    }
  }

  void _drawSun(Canvas canvas, Offset center, double radius) {
    if (enableGlow) {
      final glowPaint = Paint()
        ..color = const Color(0xFFFFB74D).withValues(alpha: 0.42)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.55);
      canvas.drawCircle(center, radius * 1.15, glowPaint);
    }

    final sunPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFD54F), Color(0xFFFF9800), Color(0xFFF57C00)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, sunPaint);
  }

  void _drawCrescentMoon(Canvas canvas, Offset center, double radius) {
    if (enableGlow) {
      final glowPaint = Paint()
        ..color = const Color(0xFFFFCA28).withValues(alpha: 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.55);
      canvas.drawCircle(center, radius * 1.05, glowPaint);
    }

    final moonPath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    final cutoutPath = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(center.dx + radius * 0.42, center.dy - radius * 0.25),
          radius: radius * 0.85,
        ),
      );

    final crescent = Path.combine(
      PathOperation.difference,
      moonPath,
      cutoutPath,
    );
    final moonPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFE082), Color(0xFFFFA726)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawPath(crescent, moonPaint);
  }

  void _drawCloud(
    Canvas canvas,
    Offset center,
    double cloudWidth, {
    required bool isDarkCloud,
  }) {
    final h = cloudWidth * 0.55;
    final left = center.dx - cloudWidth * 0.5;
    final bottom = center.dy + h * 0.45;

    final path = Path()
      ..moveTo(left + cloudWidth * 0.22, bottom)
      ..lineTo(left + cloudWidth * 0.80, bottom)
      ..arcToPoint(
        Offset(left + cloudWidth * 0.80, bottom - h * 0.46),
        radius: Radius.circular(h * 0.23),
        clockwise: false,
      )
      ..arcToPoint(
        Offset(left + cloudWidth * 0.36, bottom - h * 0.56),
        radius: Radius.circular(h * 0.34),
        clockwise: false,
      )
      ..arcToPoint(
        Offset(left + cloudWidth * 0.22, bottom),
        radius: Radius.circular(h * 0.28),
        clockwise: false,
      )
      ..close();

    final rect = Rect.fromLTWH(left, bottom - h, cloudWidth, h);

    if (enableGlow) {
      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cloudWidth * 0.08);
      canvas.drawPath(path.shift(Offset(0, cloudWidth * 0.04)), shadowPaint);
    }

    final cloudPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDarkCloud
            ? const [Color(0xFF9E9BB0), Color(0xFF5D5970)]
            : const [Color(0xFFFFFFFF), Color(0xFFD9DCE8)],
      ).createShader(rect);

    canvas.drawPath(path, cloudPaint);
  }

  void _drawRainDrops(Canvas canvas, double w, double h) {
    final positions = [
      Offset(w * 0.34, h * 0.76),
      Offset(w * 0.50, h * 0.80),
      Offset(w * 0.66, h * 0.76),
    ];

    for (final pos in positions) {
      final r = w * 0.045;
      final dropPath = Path()
        ..moveTo(pos.dx, pos.dy - r * 1.6)
        ..quadraticBezierTo(
          pos.dx + r * 1.3,
          pos.dy + r * 0.3,
          pos.dx,
          pos.dy + r,
        )
        ..quadraticBezierTo(
          pos.dx - r * 1.3,
          pos.dy + r * 0.3,
          pos.dx,
          pos.dy - r * 1.6,
        )
        ..close();

      if (enableGlow) {
        final glow = Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.55)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.2);
        canvas.drawPath(dropPath, glow);
      }

      final dropPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7DD3FC), Color(0xFF2563EB)],
        ).createShader(Rect.fromCircle(center: pos, radius: r * 1.5));

      canvas.drawPath(dropPath, dropPaint);
    }
  }

  void _drawLightning(Canvas canvas, double w, double h) {
    final bolt = Path()
      ..moveTo(w * 0.53, h * 0.58)
      ..lineTo(w * 0.42, h * 0.74)
      ..lineTo(w * 0.51, h * 0.74)
      ..lineTo(w * 0.46, h * 0.90)
      ..lineTo(w * 0.61, h * 0.70)
      ..lineTo(w * 0.52, h * 0.70)
      ..close();

    if (enableGlow) {
      final glow = Paint()
        ..color = const Color(0xFFFACC15).withValues(alpha: 0.5)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.06);
      canvas.drawPath(bolt, glow);
    }

    final boltPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFEF08A), Color(0xFFF59E0B)],
      ).createShader(Rect.fromLTWH(w * 0.4, h * 0.58, w * 0.22, h * 0.32));

    canvas.drawPath(bolt, boltPaint);
  }

  void _drawMistLines(Canvas canvas, double w, double h) {
    final linePaint = Paint()
      ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.75)
      ..strokeWidth = h * 0.05
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.25, h * 0.72),
      Offset(w * 0.75, h * 0.72),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.32, h * 0.83),
      Offset(w * 0.68, h * 0.83),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _WeatherArtPainter oldDelegate) {
    return oldDelegate.category != category ||
        oldDelegate.weatherCode != weatherCode ||
        oldDelegate.enableGlow != enableGlow;
  }
}
