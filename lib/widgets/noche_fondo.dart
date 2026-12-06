import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Fondo animado: cielo nocturno, estrellas, luna, montañas, pinos y luciérnagas.
class NocheFondo extends StatefulWidget {
  const NocheFondo({super.key});

  @override
  State<NocheFondo> createState() => _NocheFondoState();
}

class _NocheFondoState extends State<NocheFondo>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _NochePainter(controller.value),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _NochePainter extends CustomPainter {
  final double t;

  _NochePainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Cielo
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF2B1F72),
            Color(0xFF1B1550),
            Color(0xFF110D33),
          ],
          stops: [0, 0.45, 1],
        ).createShader(rect),
    );

    final random = math.Random(7);

    // Estrellas que titilan
    for (int i = 0; i < 90; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height * 0.55;
      final fase = random.nextDouble() * math.pi * 2;
      final brillo = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * math.pi * 2 + fase));
      final radio = random.nextDouble() * 1.4 + 0.4;

      canvas.drawCircle(
        Offset(x, y),
        radio,
        Paint()..color = Colors.white.withOpacity(0.25 + 0.55 * brillo),
      );
    }

    // Luna con resplandor
    final luna = Offset(size.width * 0.74, math.min(110, size.height * 0.12));
    canvas.drawCircle(
      luna,
      70,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFE9E4FF).withOpacity(0.35),
            const Color(0xFFE9E4FF).withOpacity(0),
          ],
        ).createShader(Rect.fromCircle(center: luna, radius: 70)),
    );
    canvas.drawCircle(luna, 30, Paint()..color = const Color(0xFFF1EEFF));
    canvas.drawCircle(
      luna.translate(-8, -6),
      6,
      Paint()..color = const Color(0xFFDAD3F7),
    );
    canvas.drawCircle(
      luna.translate(9, 8),
      4,
      Paint()..color = const Color(0xFFDAD3F7),
    );

    // Montañas
    final baseMontes = math.min(size.height * 0.30, 300.0);
    _montana(canvas, size, baseMontes, const Color(0xFF3A2E8C), 0.0, 1.0);
    _montana(canvas, size, baseMontes + 30, const Color(0xFF2A2170), 0.35, 0.8);

    // Pinos
    final pinoPaint = Paint()..color = const Color(0xFF1A1450);
    final randomPinos = math.Random(3);
    double x = -10;
    while (x < size.width + 20) {
      final alto = 40 + randomPinos.nextDouble() * 55;
      final ancho = alto * 0.45;
      final yBase = baseMontes + 70 + randomPinos.nextDouble() * 12;
      final path = Path()
        ..moveTo(x, yBase)
        ..lineTo(x + ancho / 2, yBase - alto)
        ..lineTo(x + ancho, yBase)
        ..close();
      canvas.drawPath(path, pinoPaint);
      x += ancho * (0.55 + randomPinos.nextDouble() * 0.5);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, baseMontes + 68, size.width, size.height),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1450), Color(0xFF110D33)],
        ).createShader(
          Rect.fromLTWH(0, baseMontes + 68, size.width, 200),
        ),
    );

    // Luciérnagas
    final randomLuces = math.Random(11);
    for (int i = 0; i < 14; i++) {
      final bx = randomLuces.nextDouble() * size.width;
      final by = size.height * (0.35 + randomLuces.nextDouble() * 0.6);
      final fase = randomLuces.nextDouble() * math.pi * 2;
      final dx = math.sin(t * math.pi * 2 + fase) * 10;
      final dy = math.cos(t * math.pi * 2 + fase * 1.3) * 7;
      final brillo = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(t * math.pi * 4 + fase));
      final c = Offset(bx + dx, by + dy);

      canvas.drawCircle(
        c,
        7,
        Paint()..color = const Color(0xFFFDE68A).withOpacity(0.10 * brillo),
      );
      canvas.drawCircle(
        c,
        2,
        Paint()..color = const Color(0xFFFDE68A).withOpacity(0.85 * brillo),
      );
    }
  }

  void _montana(
    Canvas canvas,
    Size size,
    double base,
    Color color,
    double desfase,
    double escala,
  ) {
    final path = Path()..moveTo(0, base + 80);
    final picos = math.max(3, (size.width / 260).ceil());

    for (int i = 0; i <= picos; i++) {
      final px = size.width * (i / picos) + desfase * 120;
      final alto = (60 + ((i * 37) % 50)) * escala;
      path.lineTo(px - 70, base + 80);
      path.lineTo(px, base + 80 - alto);
      path.lineTo(px + 70, base + 80);
    }

    path
      ..lineTo(size.width, base + 80)
      ..lineTo(size.width, base + 120)
      ..lineTo(0, base + 120)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _NochePainter oldDelegate) {
    return oldDelegate.t != t;
  }
}
