import 'package:flutter/material.dart';
import 'dart:math' as math;

class AppLogo extends StatelessWidget {
  final double size;
  final bool animated;
  final bool showBackground;

  const AppLogo({
    super.key,
    this.size = 48.0,
    this.animated = false,
    this.showBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (animated) {
      return _AnimatedLogo(
        size: size,
        showBackground: showBackground,
        isDark: isDark,
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: showBackground
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(size * 0.2),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [const Color(0xFF1A1A1A), const Color(0xFF2D2D2D)]
                    : [const Color(0xFFFFFFFF), const Color(0xFFF8F9FA)],
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withOpacity(0.4)
                      : Colors.black.withOpacity(0.08),
                  blurRadius: size * 0.3,
                  offset: Offset(0, size * 0.08),
                  spreadRadius: 0,
                ),
                BoxShadow(
                  color: isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.white.withOpacity(0.8),
                  blurRadius: size * 0.1,
                  offset: Offset(0, -size * 0.02),
                  spreadRadius: 0,
                ),
              ],
            )
          : null,
      child: CustomPaint(painter: ModernMusicLogoPainter(isDark: isDark)),
    );
  }
}

class _AnimatedLogo extends StatefulWidget {
  final double size;
  final bool showBackground;
  final bool isDark;

  const _AnimatedLogo({
    required this.size,
    required this.showBackground,
    required this.isDark,
  });

  @override
  State<_AnimatedLogo> createState() => _AnimatedLogoState();
}

class _AnimatedLogoState extends State<_AnimatedLogo>
    with TickerProviderStateMixin {
  late AnimationController _floatController;
  late AnimationController _glowController;
  late Animation<double> _floatAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();

    _floatController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _glowController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    _glowAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _floatController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_floatController, _glowController]),
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _floatAnimation.value * 4),
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: widget.showBackground
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.size * 0.2),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: widget.isDark
                          ? [const Color(0xFF1A1A1A), const Color(0xFF2D2D2D)]
                          : [const Color(0xFFFFFFFF), const Color(0xFFF8F9FA)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: widget.isDark
                            ? Colors.black.withOpacity(
                                0.4 * _glowAnimation.value,
                              )
                            : Colors.black.withOpacity(
                                0.12 * _glowAnimation.value,
                              ),
                        blurRadius: widget.size * 0.4 * _glowAnimation.value,
                        offset: Offset(
                          0,
                          widget.size * 0.1 * _glowAnimation.value,
                        ),
                        spreadRadius: 0,
                      ),
                      BoxShadow(
                        color: const Color(
                          0xFF6366F1,
                        ).withOpacity(0.2 * _glowAnimation.value),
                        blurRadius: widget.size * 0.6 * _glowAnimation.value,
                        offset: const Offset(0, 0),
                        spreadRadius: 0,
                      ),
                    ],
                  )
                : null,
            child: CustomPaint(
              painter: ModernMusicLogoPainter(
                isDark: widget.isDark,
                glowIntensity: _glowAnimation.value,
              ),
            ),
          ),
        );
      },
    );
  }
}

class ModernMusicLogoPainter extends CustomPainter {
  final bool isDark;
  final double glowIntensity;

  ModernMusicLogoPainter({required this.isDark, this.glowIntensity = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Modern gradient colors
    final List<Color> gradientColors = isDark
        ? [
            const Color(0xFF6366F1), // Indigo
            const Color(0xFF8B5CF6), // Violet
            const Color(0xFFEC4899), // Pink
          ]
        : [
            const Color(0xFF4F46E5), // Indigo
            const Color(0xFF7C3AED), // Violet
            const Color(0xFFDB2777), // Pink
          ];

    // Create main gradient
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: gradientColors,
      ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.4));

    // Draw minimalist musical note
    _drawModernNote(canvas, size, paint);

    // Draw sound wave visualization
    _drawSoundWaves(canvas, size, paint);

    // Add subtle accent dots
    _drawAccentDots(canvas, size, paint);
  }

  void _drawModernNote(Canvas canvas, Size size, Paint paint) {
    final noteCenter = Offset(size.width * 0.6, size.height * 0.65);

    // Note head - more refined ellipse
    final headPaint = Paint()
      ..shader = paint.shader
      ..style = PaintingStyle.fill;

    canvas.drawOval(
      Rect.fromCenter(
        center: noteCenter,
        width: size.width * 0.22,
        height: size.width * 0.16,
      ),
      headPaint,
    );

    // Modern stem with rounded cap
    final stemPath = Path();
    final stemWidth = size.width * 0.04;
    final stemTop = Offset(
      noteCenter.dx + size.width * 0.09,
      size.height * 0.25,
    );
    final stemBottom = Offset(noteCenter.dx + size.width * 0.09, noteCenter.dy);

    stemPath.moveTo(stemTop.dx - stemWidth / 2, stemTop.dy);
    stemPath.lineTo(stemBottom.dx - stemWidth / 2, stemBottom.dy);
    stemPath.lineTo(stemBottom.dx + stemWidth / 2, stemBottom.dy);
    stemPath.lineTo(stemTop.dx + stemWidth / 2, stemTop.dy);
    stemPath.close();

    final stemPaint = Paint()
      ..shader = paint.shader
      ..style = PaintingStyle.fill;

    canvas.drawPath(stemPath, stemPaint);

    // Modern flag with curve
    final flagPath = Path();
    flagPath.moveTo(stemTop.dx, stemTop.dy);
    flagPath.quadraticBezierTo(
      stemTop.dx + size.width * 0.15,
      stemTop.dy - size.height * 0.05,
      stemTop.dx + size.width * 0.2,
      stemTop.dy + size.height * 0.08,
    );
    flagPath.quadraticBezierTo(
      stemTop.dx + size.width * 0.12,
      stemTop.dy + size.height * 0.12,
      stemTop.dx,
      stemTop.dy + size.height * 0.15,
    );
    flagPath.close();

    canvas.drawPath(flagPath, headPaint);
  }

  void _drawSoundWaves(Canvas canvas, Size size, Paint paint) {
    final waveCount = 4;
    final baseX = size.width * 0.1;

    for (int i = 0; i < waveCount; i++) {
      final waveY = size.height * 0.3 + (i * size.height * 0.12);
      final amplitude = size.height * 0.03 * (1 - i * 0.15);
      final wavelength = size.width * 0.25;

      final wavePath = Path();
      wavePath.moveTo(baseX, waveY);

      for (double x = 0; x <= size.width * 0.35; x += 2) {
        final currentX = baseX + x;
        final currentY =
            waveY + amplitude * math.sin((x / wavelength) * 2 * math.pi);
        wavePath.lineTo(currentX, currentY);
      }

      final wavePaint = Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                isDark
                    ? const Color(0xFF6366F1).withOpacity(0.8)
                    : const Color(0xFF4F46E5).withOpacity(0.8),
                isDark
                    ? const Color(0xFF8B5CF6).withOpacity(0.4 + i * 0.1)
                    : const Color(0xFF7C3AED).withOpacity(0.3 + i * 0.1),
              ],
            ).createShader(
              Rect.fromLTWH(
                baseX,
                waveY - amplitude,
                size.width * 0.35,
                amplitude * 2,
              ),
            )
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.008 * (1.2 - i * 0.15)
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(wavePath, wavePaint);
    }
  }

  void _drawAccentDots(Canvas canvas, Size size, Paint paint) {
    final dotPaint = Paint()
      ..shader = paint.shader
      ..style = PaintingStyle.fill;

    // Strategic accent dots for modern feel
    final dots = [
      Offset(size.width * 0.15, size.height * 0.2),
      Offset(size.width * 0.85, size.height * 0.15),
      Offset(size.width * 0.12, size.height * 0.8),
      Offset(size.width * 0.88, size.height * 0.85),
    ];

    for (int i = 0; i < dots.length; i++) {
      final radius = size.width * (0.015 + i * 0.005) * glowIntensity;
      canvas.drawCircle(dots[i], radius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
