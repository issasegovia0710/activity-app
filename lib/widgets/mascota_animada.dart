import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Expresiones disponibles (vienen de la hoja de personaje).
enum ExpresionMascota { feliz, sorpresa, dormida, decidida }

ExpresionMascota expresionDesdeTexto(String? valor) {
  switch ((valor ?? '').toLowerCase()) {
    case 'sorpresa':
      return ExpresionMascota.sorpresa;
    case 'dormida':
      return ExpresionMascota.dormida;
    case 'decidida':
      return ExpresionMascota.decidida;
    default:
      return ExpresionMascota.feliz;
  }
}

String rutaCara(ExpresionMascota expresion) {
  return 'assets/mascota/cara_${expresion.name}.png';
}

/// Lobito animado: respira, flota, mueve la cola y salta al tocarlo.
/// Al tocarlo muestra una burbuja con su expresión.
class MascotaAnimada extends StatefulWidget {
  final double alto;
  final ExpresionMascota? expresion;
  final bool dormida;
  final bool mostrarSombra;
  final VoidCallback? onTap;

  const MascotaAnimada({
    super.key,
    this.alto = 180,
    this.expresion,
    this.dormida = false,
    this.mostrarSombra = true,
    this.onTap,
  });

  @override
  State<MascotaAnimada> createState() => MascotaAnimadaState();
}

class MascotaAnimadaState extends State<MascotaAnimada>
    with TickerProviderStateMixin {
  late final AnimationController respirar;
  late final AnimationController salto;

  ExpresionMascota? burbuja;
  int _tokenBurbuja = 0;

  @override
  void initState() {
    super.initState();

    respirar = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    salto = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void dispose() {
    respirar.dispose();
    salto.dispose();
    super.dispose();
  }

  /// Hace saltar a la mascota y muestra una expresión por unos segundos.
  void reaccionar([ExpresionMascota expresion = ExpresionMascota.feliz]) {
    salto.forward(from: 0);
    final token = ++_tokenBurbuja;

    setState(() {
      burbuja = expresion;
    });

    Future.delayed(const Duration(milliseconds: 2400), () {
      if (!mounted || token != _tokenBurbuja) return;
      setState(() {
        burbuja = null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final alto = widget.alto;
    final ancho = alto * 0.83;
    final mostrarBurbuja = burbuja ?? widget.expresion;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        reaccionar(
          widget.dormida ? ExpresionMascota.sorpresa : ExpresionMascota.feliz,
        );
        widget.onTap?.call();
      },
      child: SizedBox(
        width: ancho + alto * 0.25,
        height: alto * 1.12,
        child: AnimatedBuilder(
          animation: Listenable.merge([respirar, salto]),
          builder: (context, _) {
            final r = Curves.easeInOut.transform(respirar.value);
            final s = salto.value;
            // Salto con rebote: sube y baja una vez.
            final alturaSalto = math.sin(s * math.pi) * alto * 0.16;
            final aplastar = s > 0.85 ? (1 - s) * 0.5 : 0.0;
            final flotar = widget.dormida ? 0.0 : r * 4;
            final escalaY = 1 + r * 0.025 - aplastar * 0.2;
            final escalaX = 1 - r * 0.01 + aplastar * 0.15;
            final inclinacion = widget.dormida ? 0.0 : (r - 0.5) * 0.04;

            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                if (widget.mostrarSombra)
                  Positioned(
                    bottom: 2,
                    child: Container(
                      width: ancho * (0.7 - alturaSalto / alto * 0.6),
                      height: alto * 0.07,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: Colors.black.withOpacity(0.28),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: alto * 0.03 + flotar + alturaSalto,
                  child: Transform.rotate(
                    alignment: Alignment.bottomCenter,
                    angle: inclinacion,
                    child: Transform.scale(
                    alignment: Alignment.bottomCenter,
                    scaleX: escalaX,
                    scaleY: escalaY,
                    child: Opacity(
                      opacity: widget.dormida ? 0.92 : 1,
                      child: Image.asset(
                        'assets/mascota/mascota.png',
                        height: alto,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  ),
                  ),
                ),
                if (widget.dormida && mostrarBurbuja == null)
                  Positioned(
                    top: alto * 0.02 - r * 6,
                    right: alto * 0.02,
                    child: Opacity(
                      opacity: 0.4 + r * 0.6,
                      child: Text(
                        'z Z z',
                        style: TextStyle(
                          color: const Color(0xFFC4B5FD),
                          fontSize: alto * 0.1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                if (mostrarBurbuja != null)
                  Positioned(
                    top: -alto * 0.08,
                    right: 0,
                    child: _BurbujaExpresion(
                      expresion: mostrarBurbuja,
                      tamano: alto * 0.42,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BurbujaExpresion extends StatelessWidget {
  final ExpresionMascota expresion;
  final double tamano;

  const _BurbujaExpresion({required this.expresion, required this.tamano});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(expresion),
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.elasticOut,
      builder: (context, valor, child) {
        return Transform.scale(scale: valor, child: child);
      },
      child: Container(
        width: tamano,
        height: tamano,
        padding: EdgeInsets.all(tamano * 0.06),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFC4B5FD), width: 3),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8B5CF6).withOpacity(0.45),
              blurRadius: 16,
            ),
          ],
        ),
        child: ClipOval(
          child: Image.asset(rutaCara(expresion), fit: BoxFit.contain),
        ),
      ),
    );
  }
}
