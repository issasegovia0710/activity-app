import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Ruleta de premios de la tortuga. Las rebanadas se dibujan del mismo tamaño para que se lean bien;
/// la probabilidad real de cada premio la decide el servidor y se muestra en la tabla.
class RuletaMascota extends StatefulWidget {
  final List<Map<String, dynamic>> premios;
  final bool puedeGirar;
  final String textoBoton;

  /// Pide el giro al servidor y regresa el índice del premio ganado (o null si falló).
  final Future<int?> Function() onGirar;
  final ValueChanged<int>? onTermino;
  final double tamano;

  const RuletaMascota({
    super.key,
    required this.premios,
    required this.puedeGirar,
    required this.textoBoton,
    required this.onGirar,
    this.onTermino,
    this.tamano = 280,
  });

  @override
  State<RuletaMascota> createState() => _RuletaMascotaState();
}

class _RuletaMascotaState extends State<RuletaMascota>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  Animation<double>? giro;
  double angulo = 0;
  bool girando = false;

  static const List<Color> colores = [
    Color(0xFF8B5CF6),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFE11D48),
    Color(0xFF6366F1),
  ];

  @override
  void initState() {
    super.initState();
    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> girar() async {
    if (girando || !widget.puedeGirar || widget.premios.isEmpty) return;

    setState(() => girando = true);

    final indice = await widget.onGirar();

    if (!mounted) return;

    if (indice == null) {
      setState(() => girando = false);
      return;
    }

    final n = widget.premios.length;
    final rebanada = 2 * math.pi / n;
    // Gira 6 vueltas y deja el centro de la rebanada ganadora bajo el indicador (arriba).
    final destinoBase = -(indice + 0.5) * rebanada;
    final actualNormalizado = angulo % (2 * math.pi);
    var ajuste = (destinoBase - actualNormalizado) % (2 * math.pi);
    if (ajuste < 0) ajuste += 2 * math.pi;
    final destino = angulo + 6 * 2 * math.pi + ajuste;

    giro = Tween<double>(begin: angulo, end: destino).animate(
      CurvedAnimation(parent: controller, curve: Curves.easeOutCubic),
    );

    await controller.forward(from: 0);

    if (!mounted) return;

    setState(() {
      angulo = destino;
      girando = false;
    });

    widget.onTermino?.call(indice);
  }

  @override
  Widget build(BuildContext context) {
    final tamano = widget.tamano;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: tamano,
          height: tamano + 16,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: 16,
                child: AnimatedBuilder(
                  animation: controller,
                  builder: (context, _) {
                    final valor = giro?.value ?? angulo;

                    return Transform.rotate(
                      angle: valor,
                      child: SizedBox(
                        width: tamano,
                        height: tamano,
                        child: CustomPaint(
                          painter: _RuletaPainter(
                            etiquetas: widget.premios
                                .map((p) => (p['nombre'] ?? '').toString())
                                .toList(),
                            colores: colores,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Centro
              Positioned(
                top: 16 + tamano / 2 - 30,
                child: GestureDetector(
                  onTap: girar,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFFACC15), width: 4),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10),
                      ],
                    ),
                    child: const Icon(Icons.pets, color: Color(0xFF16A34A), size: 30),
                  ),
                ),
              ),
              // Indicador
              Positioned(
                top: 0,
                child: CustomPaint(
                  size: const Size(30, 34),
                  painter: _IndicadorPainter(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: widget.puedeGirar && !girando ? girar : null,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF16A34A),
            disabledBackgroundColor: Colors.white.withOpacity(0.15),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            shape: const StadiumBorder(),
          ),
          icon: girando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.casino_rounded, color: Colors.white),
          label: Text(
            girando ? 'Girando...' : widget.textoBoton,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
          ),
        ),
      ],
    );
  }
}

class _RuletaPainter extends CustomPainter {
  final List<String> etiquetas;
  final List<Color> colores;

  _RuletaPainter({required this.etiquetas, required this.colores});

  @override
  void paint(Canvas canvas, Size size) {
    final n = etiquetas.length;
    if (n == 0) return;

    final centro = size.center(Offset.zero);
    final radio = size.width / 2;
    final rect = Rect.fromCircle(center: centro, radius: radio);
    final rebanada = 2 * math.pi / n;

    // Borde
    canvas.drawCircle(centro, radio, Paint()..color = const Color(0xFFFACC15));

    for (int i = 0; i < n; i++) {
      final inicio = -math.pi / 2 + i * rebanada;

      canvas.drawArc(
        rect.deflate(6),
        inicio,
        rebanada,
        true,
        Paint()..color = colores[i % colores.length],
      );

      canvas.drawArc(
        rect.deflate(6),
        inicio,
        rebanada,
        true,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withOpacity(0.7),
      );

      // Texto a lo largo del radio
      final medio = inicio + rebanada / 2;
      canvas.save();
      canvas.translate(centro.dx, centro.dy);
      canvas.rotate(medio);

      final texto = TextPainter(
        text: TextSpan(
          text: etiquetas[i],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            shadows: [Shadow(color: Colors.black54, blurRadius: 3)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: radio * 0.62);

      texto.paint(canvas, Offset(radio * 0.30, -texto.height / 2));
      canvas.restore();
    }

    // Puntitos del borde
    for (int i = 0; i < n * 3; i++) {
      final a = -math.pi / 2 + i * (2 * math.pi / (n * 3));
      canvas.drawCircle(
        centro + Offset(math.cos(a), math.sin(a)) * (radio - 3),
        2.5,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RuletaPainter oldDelegate) {
    return oldDelegate.etiquetas.join('|') != etiquetas.join('|');
  }
}

class _IndicadorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();

    canvas.drawShadow(path, Colors.black, 4, false);
    canvas.drawPath(path, Paint()..color = const Color(0xFFE11D48));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
