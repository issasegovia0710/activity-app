import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/night_theme.dart';
import '../services/api_service.dart';
import '../widgets/mascota_animada.dart';
import '../widgets/noche_fondo.dart';

/// Sección de la mascota: convivir con ella y subirla de nivel con tu XP.
/// Cada nivel de la mascota da +1% de XP en tus misiones.
class MascotaScreen extends StatefulWidget {
  const MascotaScreen({super.key});

  @override
  State<MascotaScreen> createState() => _MascotaScreenState();
}

class _MascotaScreenState extends State<MascotaScreen> {
  final GlobalKey<MascotaAnimadaState> mascotaKey = GlobalKey<MascotaAnimadaState>();
  final TextEditingController cantidadController = TextEditingController();

  Map<String, dynamic>? datos;
  bool cargando = true;
  bool invirtiendo = false;
  String? accionEnCurso;
  String? mensaje;

  @override
  void initState() {
    super.initState();
    cargar();
  }

  @override
  void dispose() {
    cantidadController.dispose();
    super.dispose();
  }

  Map<String, dynamic> get mascota {
    final raw = datos?['mascota'];
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  int entero(dynamic v) {
    if (v is int) return v;
    if (v is double) return v.round();
    return int.tryParse('${v ?? ''}') ?? 0;
  }

  String miles(int numero) {
    final texto = numero.abs().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < texto.length; i++) {
      if (i > 0 && (texto.length - i) % 3 == 0) buffer.write(',');
      buffer.write(texto[i]);
    }

    return numero < 0 ? '-$buffer' : buffer.toString();
  }

  /// Costo para pasar del nivel [nivel] al siguiente (igual que en el servidor).
  int costoNivel(int nivel) => 15000 + 2500 * (nivel ~/ 20);

  String limpiarError(Object e) => e.toString().replaceFirst('Exception: ', '');

  void avisar(String texto, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: error ? const Color(0xFFB91C1C) : const Color(0xFF312E81),
          content: Text(texto, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      );
  }

  Future<void> cargar() async {
    try {
      final response = await ApiService.get('/mascota');

      if (!mounted) return;

      setState(() {
        datos = response is Map ? Map<String, dynamic>.from(response) : null;
      });
    } catch (e) {
      avisar(limpiarError(e), error: true);
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  Future<void> interactuar(String accion) async {
    if (accionEnCurso != null) return;

    setState(() => accionEnCurso = accion);
    mascotaKey.currentState?.reaccionar(ExpresionMascota.feliz);

    try {
      final response = await ApiService.post('/mascota/interactuar', {'accion': accion});

      if (!mounted) return;

      setState(() {
        if (response is Map) {
          datos = Map<String, dynamic>.from(response);
          mensaje = response['mensaje']?.toString();
        }
      });

      if (response is Map) {
        mascotaKey.currentState?.reaccionar(
          expresionDesdeTexto(response['reaccion']?.toString()),
        );
      }
    } catch (e) {
      avisar(limpiarError(e), error: true);
    } finally {
      if (mounted) setState(() => accionEnCurso = null);
    }
  }

  Future<void> invertir({int? cantidad, bool subirNivel = false}) async {
    final nombre = mascota['nombre']?.toString() ?? 'tu mascota';
    final monto = subirNivel ? entero(mascota['falta_siguiente_nivel']) : (cantidad ?? 0);

    if (monto <= 0) {
      avisar('Escribe una cantidad de XP mayor a 0.', error: true);
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('¿Invertir XP?', style: TextStyle(fontWeight: FontWeight.w900)),
        content: Text(
          'Vas a darle ${miles(monto)} XP a $nombre.\n\n'
          'Tu XP total y tu nivel no bajan: se descuenta de tu XP disponible para la mascota. '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Noche.moradoFuerte),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Invertir', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => invirtiendo = true);

    try {
      final response = await ApiService.post(
        '/mascota/invertir',
        subirNivel ? {'subir_nivel': true} : {'cantidad': monto},
      );

      if (!mounted) return;

      setState(() {
        if (response is Map) datos = Map<String, dynamic>.from(response);
        cantidadController.clear();
      });

      final subio = response is Map ? entero(response['niveles_subidos']) : 0;
      mascotaKey.currentState?.reaccionar(
        subio > 0 ? ExpresionMascota.sorpresa : ExpresionMascota.feliz,
      );

      if (subio > 0) {
        await mostrarCelebracion();
      } else if (response is Map) {
        avisar(response['mensaje']?.toString() ?? 'XP invertida');
      }
    } catch (e) {
      avisar(limpiarError(e), error: true);
    } finally {
      if (mounted) setState(() => invirtiendo = false);
    }
  }

  Future<void> mostrarCelebracion() async {
    final m = mascota;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: Noche.panelDecoracion(radio: 30, borde: const Color(0xFFFACC15)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MascotaAnimada(alto: 170, expresion: ExpresionMascota.feliz),
              const SizedBox(height: 10),
              Text(
                '¡${m['nombre'] ?? 'Tu mascota'} subió al nivel ${m['nivel'] ?? 0}!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                'Ahora ganas +${m['bono_porcentaje'] ?? 0}% de XP en tus misiones.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Noche.verde, fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Noche.moradoFuerte),
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('¡Genial!', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> cambiarNombre() async {
    final controller = TextEditingController(text: mascota['nombre']?.toString() ?? '');

    final nuevo = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Nombre de tu mascota', style: TextStyle(fontWeight: FontWeight.w900)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          onSubmitted: (v) => Navigator.pop(dialogContext, v.trim()),
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Noche.moradoFuerte),
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (nuevo == null || nuevo.isEmpty || !mounted) return;

    try {
      final response = await ApiService.put('/mascota/nombre', {'nombre': nuevo});
      if (!mounted) return;
      setState(() {
        if (response is Map) datos = Map<String, dynamic>.from(response);
      });
      mascotaKey.currentState?.reaccionar(ExpresionMascota.sorpresa);
    } catch (e) {
      avisar(limpiarError(e), error: true);
    }
  }

  // ============================================================
  // INTERFAZ
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Noche.fondo,
      body: Stack(
        children: [
          const Positioned.fill(child: NocheFondo()),
          SafeArea(
            child: cargando
                ? const Center(child: CircularProgressIndicator(color: Colors.white))
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final ancho = constraints.maxWidth >= 900;

                      return RefreshIndicator(
                        onRefresh: cargar,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                          children: [
                            buildBarra(),
                            const SizedBox(height: 10),
                            if (ancho)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 5, child: buildEscenario(alto: 300)),
                                  const SizedBox(width: 18),
                                  Expanded(
                                    flex: 6,
                                    child: Column(
                                      children: [
                                        buildNivel(),
                                        const SizedBox(height: 14),
                                        buildInvertir(),
                                        const SizedBox(height: 14),
                                        buildCostos(),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            else ...[
                              buildEscenario(alto: 220),
                              const SizedBox(height: 14),
                              buildNivel(),
                              const SizedBox(height: 14),
                              buildInvertir(),
                              const SizedBox(height: 14),
                              buildCostos(),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget buildBarra() {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.pop(context),
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFF2A2270).withOpacity(0.9),
          ),
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        ),
        const SizedBox(width: 10),
        const Icon(Icons.pets, color: Noche.lila),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'Mascota',
            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
          ),
        ),
        IconButton(
          tooltip: 'Recargar',
          onPressed: cargar,
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFF2A2270).withOpacity(0.9),
          ),
          icon: const Icon(Icons.refresh, color: Colors.white),
        ),
      ],
    );
  }

  String textoEstado(String estado) {
    switch (estado) {
      case 'dormida':
        return 'Está dormida 💤';
      case 'aburrida':
        return 'Se siente aburrida, ¡juega con ella!';
      case 'tranquila':
        return 'Está tranquila';
      default:
        return '¡Está feliz!';
    }
  }

  Widget buildEscenario({required double alto}) {
    final m = mascota;
    final animo = entero(m['animo']);
    final estado = m['estado']?.toString() ?? 'feliz';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: Noche.panelDecoracion(radio: 28),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                width: alto * 1.1,
                height: alto * 0.16,
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B3470),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 8)),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: alto * 0.07),
                child: MascotaAnimada(
                  key: mascotaKey,
                  alto: alto,
                  mostrarSombra: false,
                  dormida: estado == 'dormida',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  m['nombre']?.toString() ?? 'Tu mascota',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(
                tooltip: 'Cambiar nombre',
                onPressed: cambiarNombre,
                icon: const Icon(Icons.edit_rounded, color: Noche.lila, size: 20),
              ),
            ],
          ),
          Text(
            textoEstado(estado),
            style: const TextStyle(color: Noche.textoSuave, fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.favorite_rounded, color: Color(0xFFFB7185), size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: animo / 100,
                    minHeight: 12,
                    backgroundColor: Colors.white.withOpacity(0.12),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFFB7185)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$animo%',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          if (mensaje != null) ...[
            const SizedBox(height: 12),
            Text(
              mensaje!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w800),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              botonAccion('acariciar', 'Acariciar', Icons.back_hand_rounded, const Color(0xFFF472B6)),
              botonAccion('jugar', 'Jugar', Icons.sports_baseball_rounded, const Color(0xFF38BDF8)),
              botonAccion('premio', 'Premio', Icons.cookie_rounded, const Color(0xFFF59E0B)),
              botonAccion('explorar', 'Explorar', Icons.forest_rounded, const Color(0xFF34D399)),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Convivir con ella sube su ánimo. Toca a la mascota para verla reaccionar.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Noche.textoTenue, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget botonAccion(String id, String texto, IconData icono, Color color) {
    final cargandoEste = accionEnCurso == id;

    return SizedBox(
      width: 120,
      child: FilledButton.icon(
        onPressed: accionEnCurso == null ? () => interactuar(id) : null,
        style: FilledButton.styleFrom(
          backgroundColor: color.withOpacity(0.9),
          disabledBackgroundColor: color.withOpacity(0.4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        icon: cargandoEste
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Icon(icono, color: Colors.white, size: 18),
        label: Text(
          texto,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }

  Widget buildNivel() {
    final m = mascota;
    final nivel = entero(m['nivel']);
    final progreso = entero(m['exp_progreso']);
    final costo = entero(m['costo_siguiente_nivel']) == 0 ? costoNivel(nivel) : entero(m['costo_siguiente_nivel']);
    final falta = entero(m['falta_siguiente_nivel']);
    final bono = entero(m['bono_porcentaje']);
    final valor = costo == 0 ? 0.0 : progreso / costo;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: Noche.panelDecoracion(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFFACC15), size: 30),
              const SizedBox(width: 6),
              Text(
                'Nivel $nivel',
                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Noche.verde.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Noche.verde.withOpacity(0.7)),
                ),
                child: Text(
                  '+$bono% XP',
                  style: const TextStyle(color: Noche.verde, fontSize: 15, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 14,
              color: Colors.white.withOpacity(0.12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: valor < 0 ? 0.0 : (valor > 1 ? 1.0 : valor),
                  heightFactor: 1,
                  child: Container(
                    decoration: const BoxDecoration(gradient: Noche.barraXp),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${miles(progreso)} / ${miles(costo)} XP · faltan ${miles(falta)} XP para el nivel ${nivel + 1}',
            style: const TextStyle(color: Noche.textoSuave, fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            bono == 0
                ? 'Sube a tu mascota de nivel para ganar +1% de XP en tus misiones por cada nivel.'
                : 'Por tener a tu mascota en nivel $nivel ganas +$bono% de XP en cada misión y vida diaria.',
            style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget buildInvertir() {
    final m = mascota;
    final saldo = entero(datos?['saldo_exp']);
    final total = entero(datos?['exp_total']);
    final falta = entero(m['falta_siguiente_nivel']);
    final alcanza = saldo >= falta && falta > 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: Noche.panelDecoracion(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bolt_rounded, color: Color(0xFFFACC15)),
              SizedBox(width: 6),
              Text(
                'Dale tu experiencia',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Disponible: ${miles(saldo)} XP',
            style: const TextStyle(color: Noche.verde, fontSize: 22, fontWeight: FontWeight.w900),
          ),
          Text(
            'De tus ${miles(total)} XP totales ya invertiste ${miles(entero(m['exp_invertida_total']))} XP.',
            style: const TextStyle(color: Noche.textoTenue, fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: alcanza && !invirtiendo ? () => invertir(subirNivel: true) : null,
              style: FilledButton.styleFrom(
                backgroundColor: Noche.moradoFuerte,
                disabledBackgroundColor: Colors.white.withOpacity(0.12),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: invirtiendo
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.arrow_upward_rounded, color: Colors.white),
              label: Text(
                alcanza
                    ? 'Subir al nivel ${entero(m['nivel']) + 1} (${miles(falta)} XP)'
                    : 'Te faltan ${miles(falta - saldo)} XP para subirla',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: cantidadController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                  decoration: InputDecoration(
                    hintText: 'Otra cantidad de XP',
                    hintStyle: const TextStyle(color: Noche.textoTenue),
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFF1B1550).withOpacity(0.7),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Noche.borde.withOpacity(0.6)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Noche.borde.withOpacity(0.6)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: invirtiendo
                    ? null
                    : () => invertir(cantidad: int.tryParse(cantidadController.text.trim())),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Noche.lila),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Invertir', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Tu XP total y tu nivel no bajan al invertir: solo se descuenta de tu XP disponible para la mascota.',
            style: TextStyle(color: Noche.textoTenue, fontSize: 12, fontWeight: FontWeight.w700, height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget buildCostos() {
    final nivel = entero(mascota['nivel']);
    final tramoActual = nivel ~/ 20;
    final filas = List.generate(4, (i) {
      final tramo = tramoActual + i - (tramoActual > 0 ? 1 : 0);
      final desde = tramo * 20;
      final hasta = desde + 19;
      return {'rango': 'Niveles $desde a $hasta', 'costo': costoNivel(desde), 'actual': tramo == tramoActual};
    });

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: Noche.panelDecoracion(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Costo por nivel',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          const Text(
            'Cada 20 niveles el costo sube 2,500 XP.',
            style: TextStyle(color: Noche.textoTenue, fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          ...filas.map((f) {
            final actual = f['actual'] == true;

            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: actual ? Noche.morado.withOpacity(0.25) : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: actual ? Noche.lila : Colors.transparent),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${f['rango']}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(
                    '${miles(f['costo'] as int)} XP c/u',
                    style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
