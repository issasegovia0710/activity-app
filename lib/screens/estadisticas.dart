import 'package:flutter/material.dart';

import '../config/night_theme.dart';
import '../services/api_service.dart';
import '../widgets/noche_fondo.dart';
import '../widgets/noche_widgets.dart';

/// Estadísticas con el estilo noche: nivel, conteos, progreso, XP de la semana y categorías.
class EstadisticasScreen extends StatefulWidget {
  const EstadisticasScreen({super.key});

  @override
  State<EstadisticasScreen> createState() => _EstadisticasScreenState();
}

class _EstadisticasScreenState extends State<EstadisticasScreen> {
  Map<String, dynamic>? usuario;
  Map<String, dynamic>? nivelInfo;
  Map<String, dynamic>? resumen;
  Map<String, dynamic>? mascota;
  List<Map<String, dynamic>> actividades = [];
  DateTime ahora = DateTime.now();

  bool cargando = true;
  bool argsCargados = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (argsCargados) return;
    argsCargados = true;

    final argsRaw = ModalRoute.of(context)?.settings.arguments;

    if (argsRaw is Map) {
      final args = Map<String, dynamic>.from(argsRaw);
      if (args['usuario'] is Map) usuario = Map<String, dynamic>.from(args['usuario']);
      if (args['nivelInfo'] is Map) nivelInfo = Map<String, dynamic>.from(args['nivelInfo']);
    }

    cargarDatos();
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

  DateTime? fecha(dynamic valor) {
    if (valor == null) return null;
    final limpio = valor
        .toString()
        .trim()
        .replaceAll('T', ' ')
        .replaceAll(RegExp(r'\.\d+'), '')
        .replaceAll(RegExp(r'Z$', caseSensitive: false), '');
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:\s+(\d{1,2}):(\d{2})(?::(\d{2}))?)?').firstMatch(limpio);
    if (m == null) return null;
    return DateTime(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
      int.tryParse(m.group(4) ?? '0') ?? 0,
      int.tryParse(m.group(5) ?? '0') ?? 0,
      int.tryParse(m.group(6) ?? '0') ?? 0,
    );
  }

  Future<void> cargarDatos() async {
    setState(() => cargando = true);

    Future<dynamic> seguro(String ruta) async {
      try {
        return await ApiService.get(ruta);
      } catch (_) {
        return null;
      }
    }

    final respuestas = await Future.wait([
      seguro('/auth/nivel'),
      seguro('/actividades'),
      seguro('/actividades/resumen'),
      seguro('/mascotas'),
    ]);

    if (!mounted) return;

    setState(() {
      final nivel = respuestas[0];
      if (nivel is Map) {
        if (nivel['usuario'] is Map) usuario = Map<String, dynamic>.from(nivel['usuario']);
        if (nivel['nivel_info'] is Map) nivelInfo = Map<String, dynamic>.from(nivel['nivel_info']);
      }

      final lista = respuestas[1];
      if (lista is Map && lista['actividades'] is List) {
        actividades = (lista['actividades'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        ahora = fecha(lista['server_time']) ?? DateTime.now();
      }

      final r = respuestas[2];
      if (r is Map) resumen = Map<String, dynamic>.from(r);

      final m = respuestas[3];
      if (m is Map) {
        final bonos = m['bonos'] is Map ? Map<String, dynamic>.from(m['bonos']) : <String, dynamic>{};
        mascota = {
          'bono_porcentaje': bonos['porcentaje_total'] ?? 0,
          'extra_fijo': bonos['extra_fijo'] ?? 0,
          'monedas': m['monedas'] ?? 0,
        };
      }

      cargando = false;
    });
  }

  // ---------- Conteos ----------

  String estatus(Map<String, dynamic> a) => (a['estatus'] ?? '').toString().toLowerCase();

  bool pendiente(Map<String, dynamic> a) {
    final e = estatus(a);
    return e.isEmpty || e == 'pendiente' || e == 'activa' || e == 'activo';
  }

  String estadoTiempo(Map<String, dynamic> a) {
    final e = estatus(a);
    if (e == 'completada') return 'terminada';
    if (e == 'no_cumplida' || e == 'fallida' || e == 'vencida') return 'vencida';

    final inicio = fecha(a['fecha_inicio']);
    final fin = fecha(a['fecha_fin']);

    if (inicio != null && inicio.isAfter(ahora)) return 'proxima';
    if (fin != null && fin.add(const Duration(hours: 1)).isBefore(ahora)) return 'vencida';
    return 'en_proceso';
  }

  int contar(String estado) => actividades.where((a) => estadoTiempo(a) == estado).length;

  List<MapEntry<String, List<int>>> get categorias {
    final mapa = <String, List<int>>{};

    for (final a in actividades) {
      final tipo = (a['tipo'] ?? 'Sin categoría').toString().trim();
      final clave = tipo.isEmpty ? 'Sin categoría' : tipo;
      mapa.putIfAbsent(clave, () => [0, 0]);
      mapa[clave]![1] += 1;
      if (estatus(a) == 'completada') mapa[clave]![0] += 1;
    }

    final lista = mapa.entries.toList()..sort((x, y) => y.value[1].compareTo(x.value[1]));
    return lista.take(6).toList();
  }

  // ---------- Interfaz ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Noche.fondo,
      body: Stack(
        children: [
          const Positioned.fill(child: NocheFondo()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final ancho = constraints.maxWidth;
                final escritorio = ancho >= 900;
                final anchoUtil = ancho - 36;

                return RefreshIndicator(
                  onRefresh: cargarDatos,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
                    children: [
                      EncabezadoNoche(
                        titulo: 'Estadísticas',
                        subtitulo: 'Resumen de tu progreso',
                        icono: Icons.bar_chart_rounded,
                        acciones: [
                          BotonRedondoNoche(
                            icono: Icons.refresh,
                            tooltip: 'Recargar',
                            cargando: cargando,
                            onTap: cargarDatos,
                          ),
                        ],
                      ),
                      if (cargando && actividades.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 80),
                          child: Center(child: CircularProgressIndicator(color: Colors.white)),
                        )
                      else ...[
                        buildNivel(escritorio),
                        const SizedBox(height: 14),
                        buildConteos(escritorio ? 4 : (anchoUtil >= 520 ? 4 : 2), anchoUtil),
                        const SizedBox(height: 14),
                        if (escritorio)
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: buildProgreso()),
                                const SizedBox(width: 14),
                                Expanded(flex: 2, child: buildSemana()),
                              ],
                            ),
                          )
                        else ...[
                          buildProgreso(),
                          const SizedBox(height: 14),
                          buildSemana(),
                        ],
                        const SizedBox(height: 14),
                        buildCategorias(),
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

  Widget buildNivel(bool escritorio) {
    final xp = entero(usuario?['exp']);
    final nivel = entero(usuario?['nivel'] ?? nivelInfo?['nivel']);
    final inicio = entero(nivelInfo?['exp_nivel_actual']);
    final siguiente = entero(nivelInfo?['exp_siguiente_nivel']);
    final faltan = entero(nivelInfo?['exp_para_subir']);
    final porcentaje = entero(nivelInfo?['porcentaje']);
    final dentro = siguiente > inicio ? xp - inicio : 0;
    final rango = (nivelInfo?['rango'] ?? Noche.rangoPorNivel(nivel)).toString();

    final numero = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Experiencia total',
          style: TextStyle(color: Noche.textoSuave, fontSize: 13, fontWeight: FontWeight.w800),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '${miles(xp)} XP',
            style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _pildora(Icons.star_rounded, 'Nivel $nivel', const Color(0xFFFACC15)),
            _pildora(Icons.emoji_events, 'Rango $rango', Noche.lila),
          ],
        ),
      ],
    );

    final barra = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          siguiente > inicio ? '${miles(dentro)} / ${miles(siguiente - inicio)} XP del nivel' : 'Nivel máximo',
          textAlign: TextAlign.right,
          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        BarraGradiente(valor: porcentaje / 100, alto: 16),
        const SizedBox(height: 8),
        Text(
          faltan > 0 ? 'Faltan ${miles(faltan)} XP para el nivel ${nivel + 1}' : '¡Listo para subir!',
          style: const TextStyle(color: Noche.textoSuave, fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    );

    return PanelNoche(
      radio: 26,
      padding: const EdgeInsets.all(20),
      child: escritorio
          ? Row(
              children: [
                Expanded(flex: 4, child: numero),
                const SizedBox(width: 24),
                Expanded(flex: 5, child: barra),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [numero, const SizedBox(height: 16), barra],
            ),
    );
  }

  Widget _pildora(IconData icono, String texto, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1550).withOpacity(0.8),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 15, color: color),
          const SizedBox(width: 5),
          Text(texto, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget buildConteos(int columnas, double anchoUtil) {
    final datos = [
      ['Pendientes', '${contar('en_proceso') + contar('proxima')}', Icons.assignment_outlined, const Color(0xFFF59E0B)],
      ['En proceso', '${contar('en_proceso')}', Icons.play_circle_outline_rounded, const Color(0xFF10B981)],
      ['Próximas', '${contar('proxima')}', Icons.schedule_rounded, const Color(0xFF6366F1)],
      ['Terminadas', '${contar('terminada')}', Icons.check_circle_rounded, const Color(0xFF22C55E)],
      ['Vencidas', '${contar('vencida')}', Icons.warning_amber_rounded, const Color(0xFFE11D48)],
      ['Total', '${actividades.length}', Icons.flag_rounded, const Color(0xFF8B5CF6)],
      ['Racha', '${entero(resumen?['racha_dias'])} días', Icons.local_fire_department_rounded, const Color(0xFFF97316)],
      ['Bono mascotas', '+${entero(mascota?['bono_porcentaje'])}% XP${entero(mascota?['extra_fijo']) > 0 ? ' +${entero(mascota?['extra_fijo'])}' : ''}', Icons.pets, const Color(0xFF0EA5E9)],
      ['Monedas', '${entero(mascota?['monedas'])}', Icons.monetization_on_rounded, const Color(0xFFF59E0B)],
    ];

    const espacio = 12.0;
    final ancho = ((anchoUtil - espacio * (columnas - 1)) / columnas).floorToDouble();

    return Wrap(
      spacing: espacio,
      runSpacing: espacio,
      children: datos.map((d) {
        final color = d[3] as Color;

        return SizedBox(
          width: ancho,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color.withOpacity(0.30), color.withOpacity(0.10)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withOpacity(0.55), width: 1.3),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(13)),
                  child: Icon(d[2] as IconData, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          d[1] as String,
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                        ),
                      ),
                      Text(
                        d[0] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Noche.textoSuave, fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget buildProgreso() {
    final p = resumen?['progreso'] is Map ? Map<String, dynamic>.from(resumen!['progreso']) : <String, dynamic>{};
    final porcentaje = entero(p['porcentaje']);

    return PanelNoche(
      child: Column(
        children: [
          const Row(
            children: [
              Icon(Icons.insights_rounded, color: Noche.cian),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Efectividad',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AnilloProgreso(valor: porcentaje / 100, tamano: 130),
          const SizedBox(height: 12),
          Text(
            '${entero(p['terminadas'])} terminadas de ${entero(p['terminadas']) + entero(p['vencidas'])} cerradas',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Noche.textoSuave, fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget buildSemana() {
    final semana = resumen?['exp_por_dia'];
    final dias = semana is List ? semana.whereType<Map>().toList() : <Map>[];
    final valores = dias.map((d) => entero(d['exp'])).toList();
    final maximo = valores.fold<int>(1, (a, b) => b > a ? b : a);
    const nombres = ['L', 'M', 'Mi', 'J', 'V', 'S', 'D'];

    return PanelNoche(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt_rounded, color: Color(0xFFFACC15)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'XP de los últimos 7 días',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                ),
              ),
              Text(
                '+${miles(entero(resumen?['exp_semana']))}',
                style: const TextStyle(color: Noche.verde, fontSize: 18, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(dias.length, (i) {
                final valor = valores[i];
                final f = fecha(dias[i]['dia']);
                final etiqueta = f == null ? '' : nombres[f.weekday - 1];
                final esHoy = i == dias.length - 1;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          valor == 0 ? '' : '$valor',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 6 + 100 * (valor / maximo),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: esHoy
                                  ? const [Color(0xFF3B82F6), Color(0xFFD946EF)]
                                  : [
                                      const Color(0xFF3B82F6).withOpacity(0.6),
                                      const Color(0xFF8B5CF6).withOpacity(0.6),
                                    ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          esHoy ? 'Hoy' : etiqueta,
                          style: TextStyle(
                            color: esHoy ? Colors.white : Noche.textoSuave,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCategorias() {
    final lista = categorias;

    return PanelNoche(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.category_rounded, color: Noche.rosa),
              SizedBox(width: 8),
              Text(
                'Tus categorías',
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (lista.isEmpty)
            const Text(
              'Aún no hay misiones para mostrar.',
              style: TextStyle(color: Noche.textoSuave, fontWeight: FontWeight.w700),
            ),
          ...lista.map((e) {
            final hechas = e.value[0];
            final total = e.value[1];

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          e.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        '$hechas / $total',
                        style: const TextStyle(color: Noche.textoSuave, fontSize: 13, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  BarraGradiente(valor: total == 0 ? 0.0 : hechas / total, alto: 10),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
