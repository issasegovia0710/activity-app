import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/juego.dart';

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

/// La mascota duerme de 11 pm a 7 am.
bool esHoraDeDormir([DateTime? ahora]) {
  final hora = (ahora ?? DateTime.now()).hour;
  return hora >= 23 || hora < 7;
}

/// Lobito animado: respira, flota, salta al tocarlo, cambia de expresión
/// y, si [hablar] está activo, saluda según la hora y dice frases de vez en cuando.
class MascotaAnimada extends StatefulWidget {
  final double alto;
  final ExpresionMascota? expresion;
  final bool dormida;
  final bool mostrarSombra;
  final bool hablar;
  final List<String> Function()? frasesExtra;
  final VoidCallback? onTap;
  final String especie;
  final List<String> objetos;

  const MascotaAnimada({
    super.key,
    this.alto = 180,
    this.especie = 'lobo',
    this.objetos = const [],
    this.expresion,
    this.dormida = false,
    this.mostrarSombra = true,
    this.hablar = false,
    this.frasesExtra,
    this.onTap,
  });

  @override
  State<MascotaAnimada> createState() => MascotaAnimadaState();
}

class MascotaAnimadaState extends State<MascotaAnimada>
    with TickerProviderStateMixin {
  late final AnimationController respirar;
  late final AnimationController salto;
  final math.Random azar = math.Random();

  ExpresionMascota? burbuja;
  String? frase;
  int _tokenBurbuja = 0;
  int _tokenFrase = 0;
  Timer? _timerFrases;
  Timer? _timerSaludo;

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

    if (widget.hablar) {
      _timerSaludo = Timer(const Duration(seconds: 2), () {
        if (mounted) decir(saludo(), duracion: const Duration(seconds: 6));
      });
      _programarSiguienteFrase();
    }
  }

  @override
  void dispose() {
    _timerFrases?.cancel();
    _timerSaludo?.cancel();
    respirar.dispose();
    salto.dispose();
    super.dispose();
  }

  void _programarSiguienteFrase() {
    _timerFrases?.cancel();
    // Habla sola cada 45 a 110 segundos.
    final segundos = 45 + azar.nextInt(66);

    _timerFrases = Timer(Duration(seconds: segundos), () {
      if (!mounted) return;
      decir(fraseAleatoria());
      if (!widget.dormida && azar.nextInt(3) == 0) {
        reaccionar(azar.nextBool() ? ExpresionMascota.feliz : ExpresionMascota.decidida, conSalto: false);
      }
      _programarSiguienteFrase();
    });
  }

  String saludo() {
    final hora = DateTime.now().hour;

    if (widget.dormida) return '*bostezo* Buenas noches... 😴';
    if (hora >= 5 && hora < 12) return '¡Buenos días! ☀️ ¿Listo para tus misiones?';
    if (hora >= 12 && hora < 19) return '¡Buenas tardes! 🐾';
    return '¡Buenas noches! 🌙';
  }

  String fraseAleatoria() {
    final hora = DateTime.now().hour;
    List<String> opciones;

    if (widget.dormida) {
      opciones = const [
        'Zzz...',
        '5 minutitos más... 😴',
        'Mmm... soñaba con huesitos 🦴',
        'Ya es tarde, ¿no vas a dormir? 🌙',
      ];
    } else if (hora >= 5 && hora < 12) {
      opciones = const [
        '¡Buenos días! ☀️',
        '¿Ya desayunaste?',
        '¡Hoy va a ser un gran día!',
        'Empecemos con algo fácil 💪',
        'Un vasito de agua para empezar 💧',
      ];
    } else if (hora >= 12 && hora < 19) {
      opciones = const [
        '¡Buenas tardes!',
        '¿Cómo vas con tus misiones?',
        '¡Tú puedes! 🐾',
        'No olvides estirarte un poco 🙆',
        '¿Una misión más y luego un descanso?',
      ];
    } else {
      opciones = const [
        '¡Buenas noches! 🌙',
        '¿Cerramos el día con una misión más?',
        'Ya casi es hora de descansar ✨',
        'Hoy lo hiciste bien, ¿eh?',
      ];
    }

    final extras = widget.dormida ? const <String>[] : (widget.frasesExtra?.call() ?? const <String>[]);
    final todas = [...opciones, ...extras, ...extras]; // las frases del día pesan un poco más

    return todas[azar.nextInt(todas.length)];
  }

  /// Muestra un globo de texto unos segundos.
  void decir(String texto, {Duration duracion = const Duration(seconds: 5)}) {
    final token = ++_tokenFrase;

    setState(() {
      frase = texto;
    });

    Future.delayed(duracion, () {
      if (!mounted || token != _tokenFrase) return;
      setState(() {
        frase = null;
      });
    });
  }

  /// Hace saltar a la mascota y muestra una expresión por unos segundos.
  void reaccionar(ExpresionMascota expresion, {bool conSalto = true}) {
    if (conSalto) salto.forward(from: 0);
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

  void _alTocar() {
    if (widget.dormida) {
      reaccionar(ExpresionMascota.sorpresa);
      if (widget.hablar) decir('¡Ah! Me despertaste 😳');
    } else {
      reaccionar(ExpresionMascota.feliz);
      if (widget.hablar) {
        const respuestas = ['¡Jeje, cosquillas!', '¡Hola! 🐾', '¿Jugamos?', '¡Aquí estoy!', '¡Guau! 💜'];
        decir(respuestas[azar.nextInt(respuestas.length)], duracion: const Duration(seconds: 3));
      }
    }

    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final alto = widget.alto;
    final ancho = alto * 0.83;
    final caraFija = widget.expresion ?? (widget.dormida ? ExpresionMascota.dormida : null);
    final mostrarBurbuja = burbuja ?? caraFija;
    final textoFrase = frase;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _alTocar,
      child: SizedBox(
        width: ancho + alto * 0.25,
        height: alto * 1.12,
        child: AnimatedBuilder(
          animation: Listenable.merge([respirar, salto]),
          builder: (context, _) {
            final r = Curves.easeInOut.transform(respirar.value);
            final s = salto.value;
            final alturaSalto = math.sin(s * math.pi) * alto * 0.16;
            final aplastar = s > 0.85 ? (1 - s) * 0.5 : 0.0;
            final flotar = widget.dormida ? 0.0 : r * 4;
            final escalaY = 1 + r * (widget.dormida ? 0.04 : 0.025) - aplastar * 0.2;
            final escalaX = 1 - r * 0.01 + aplastar * 0.15;
            final inclinacion = widget.dormida ? 0.05 : (r - 0.5) * 0.04;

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
                      child: ColorFiltered(
                        colorFilter: widget.dormida
                            ? const ColorFilter.mode(Color(0x332A1F6E), BlendMode.srcATop)
                            : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                        child: Image.asset(
                          Juego.imagenMascota(widget.especie),
                          height: alto,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.dormida)
                  Positioned(
                    top: alto * 0.0 - r * 8,
                    left: alto * 0.05,
                    child: Opacity(
                      opacity: 0.35 + r * 0.65,
                      child: Text(
                        'z Z z',
                        style: TextStyle(
                          color: const Color(0xFFC4B5FD),
                          fontSize: alto * 0.11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                if (widget.objetos.isNotEmpty)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: widget.objetos.take(2).map((item) {
                        return Container(
                          width: alto * 0.24,
                          height: alto * 0.24,
                          margin: const EdgeInsets.only(left: 3),
                          padding: EdgeInsets.all(alto * 0.02),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFFACC15), width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.25),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: Image.asset(Juego.imagenObjeto(item), fit: BoxFit.contain),
                        );
                      }).toList(),
                    ),
                  ),
                if (mostrarBurbuja != null)
                  Positioned(
                    top: -alto * 0.08,
                    right: 0,
                    child: _BurbujaExpresion(
                      expresion: mostrarBurbuja,
                      tamano: alto * 0.42,
                      conImagen: widget.especie == 'lobo',
                    ),
                  ),
                if (textoFrase != null)
                  Positioned(
                    bottom: alto * 1.02,
                    left: 0,
                    child: _GloboTexto(
                      key: ValueKey(textoFrase),
                      texto: textoFrase,
                      anchoMaximo: math.max(170.0, alto * 1.25),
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

class _GloboTexto extends StatelessWidget {
  final String texto;
  final double anchoMaximo;

  const _GloboTexto({super.key, required this.texto, required this.anchoMaximo});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutBack,
      builder: (context, valor, child) {
        return Opacity(
          opacity: ((valor - 0.6) / 0.4).clamp(0.0, 1.0).toDouble(),
          child: Transform.scale(
            scale: valor,
            alignment: Alignment.bottomLeft,
            child: child,
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(maxWidth: anchoMaximo),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFC4B5FD), width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8B5CF6).withOpacity(0.35),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Text(
              texto,
              style: const TextStyle(
                color: Color(0xFF1E1B4B),
                fontSize: 13,
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 22),
            child: CustomPaint(
              size: const Size(14, 9),
              painter: _ColitaPainter(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColitaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width * 0.3, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BurbujaExpresion extends StatelessWidget {
  final ExpresionMascota expresion;
  final double tamano;
  final bool conImagen;

  const _BurbujaExpresion({
    required this.expresion,
    required this.tamano,
    this.conImagen = true,
  });

  static const Map<ExpresionMascota, String> emojis = {
    ExpresionMascota.feliz: '😄',
    ExpresionMascota.sorpresa: '😮',
    ExpresionMascota.dormida: '😴',
    ExpresionMascota.decidida: '😤',
  };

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
        child: conImagen
            ? ClipOval(
                child: Image.asset(rutaCara(expresion), fit: BoxFit.contain),
              )
            : Center(
                child: Text(
                  emojis[expresion] ?? '😄',
                  style: TextStyle(fontSize: tamano * 0.5),
                ),
              ),
      ),
    );
  }
}
