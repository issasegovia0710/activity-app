import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/app_themes.dart';
import '../config/night_theme.dart';
import '../config/storage_service.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../utils/notificaciones_tareas.dart';
import '../widgets/mascota_animada.dart';
import '../widgets/mision_detalle.dart';
import '../widgets/noche_fondo.dart';
import 'activitis_dash_day.dart';
import 'mascota.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  final ActivityTheme tema = AppThemes.clasico;

  static const List<Color> coloresTipos = [
    Color(0xFF7C3AED),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
    Color(0xFF6366F1),
    Color(0xFF0EA5E9),
    Color(0xFFE11D48),
    Color(0xFF16A34A),
  ];

  static const int veinticuatroHorasMs = 24 * 60 * 60 * 1000;
  static const Duration tiempoExtraParaCumplir = Duration(hours: 1);
  static const String filtroTodosTipos = '__todos_los_tipos__';
  static const double anchoEscritorio = 1050;

  Map<String, dynamic>? usuario;
  int xpTotal = 0;
  int nivelActual = 0;
  Map<String, dynamic>? nivelInfo;

  List<Map<String, dynamic>> misiones = [];
  List<Map<String, dynamic>> misionesDiariasHoy = [];
  Map<String, dynamic>? resumen;
  Map<String, dynamic>? mascotaInfo;

  bool cargandoMisiones = false;
  bool cargandoMisionesDiarias = false;
  bool recargando = false;
  bool recargaPendiente = false;
  bool cargaInicialHecha = false;
  int? idMisionDiariaAccionando;
  int? idMisionAccionando;

  DateTime ahoraTick = DateTime.now();
  DateTime? horaServidorBase;
  DateTime? horaDispositivoBase;
  String? zonaHorariaServidor;
  bool usandoHoraServidor = false;

  String filtroMisiones = 'pendientes';
  String filtroTipoMision = filtroTodosTipos;
  String filtroTiempo = 'todas';
  String busqueda = '';
  final TextEditingController busquedaController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  final GlobalKey<MascotaAnimadaState> mascotaKey = GlobalKey<MascotaAnimadaState>();

  bool mostrarLevelUp = false;
  bool mostrarConfirmLogout = false;
  bool cerrandoSesion = false;

  Timer? timer;

  late AnimationController levelUpController;
  late AnimationController logoutController;
  late AnimationController logoutSpinController;

  late Animation<double> levelOpacityAnimation;
  late Animation<double> levelScaleAnimation;
  late Animation<double> logoutOpacityAnimation;
  late Animation<double> logoutScaleAnimation;
  late Animation<double> logoutTranslateAnimation;

  @override
  void initState() {
    super.initState();

    levelUpController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    logoutController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    logoutSpinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    levelOpacityAnimation = CurvedAnimation(
      parent: levelUpController,
      curve: Curves.easeOut,
    );

    levelScaleAnimation = Tween<double>(begin: 0.7, end: 1).animate(
      CurvedAnimation(parent: levelUpController, curve: Curves.elasticOut),
    );

    logoutOpacityAnimation = CurvedAnimation(
      parent: logoutController,
      curve: Curves.easeOut,
    );

    logoutScaleAnimation = Tween<double>(begin: 0.82, end: 1).animate(
      CurvedAnimation(parent: logoutController, curve: Curves.easeOutBack),
    );

    logoutTranslateAnimation = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(parent: logoutController, curve: Curves.easeOutBack),
    );

    timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;

      final antes = ahoraTick;

      setState(() {
        ahoraTick = obtenerAhoraActual();
        misiones = recalcularCuentasRegresivas(misiones);
      });

      // Al cambiar de día se reinician vida diaria y terminadas.
      if (!esMismaFecha(antes, ahoraTick)) {
        recargarTodo();
      }
    });

    cargarDatosIniciales();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final args = ModalRoute.of(context)?.settings.arguments;

    if (usuario == null && args is Map<String, dynamic>) {
      usuario = args['usuario'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(args['usuario'])
          : args;

      xpTotal = toInt(usuario?['exp'], 0);
      nivelActual = toInt(usuario?['nivel'], 1);

      if (args['nivelInfo'] is Map<String, dynamic>) {
        nivelInfo = Map<String, dynamic>.from(args['nivelInfo']);
      } else if (args['nivel_info'] is Map<String, dynamic>) {
        nivelInfo = Map<String, dynamic>.from(args['nivel_info']);
      }
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    busquedaController.dispose();
    scrollController.dispose();
    levelUpController.dispose();
    logoutController.dispose();
    logoutSpinController.dispose();
    super.dispose();
  }

  Future<void> cargarDatosIniciales() async {
    final usuarioGuardado = await AuthService.getUsuario();

    if (!mounted) return;

    if (usuario == null && usuarioGuardado != null) {
      setState(() {
        usuario = usuarioGuardado;
        xpTotal = toInt(usuarioGuardado['exp'], 0);
        nivelActual = toInt(usuarioGuardado['nivel'], 0);
      });
    }

    await recargarTodo();
  }

  int toInt(dynamic value, int fallback) {
    if (value == null) return fallback;

    if (value is int) return value;

    if (value is double) return value.round();

    return int.tryParse(value.toString()) ?? fallback;
  }

  double toDouble(dynamic value, double fallback) {
    if (value == null) return fallback;

    if (value is double) return value;

    if (value is int) return value.toDouble();

    return double.tryParse(value.toString()) ?? fallback;
  }

  int? intDesdeMapa(Map<String, dynamic>? mapa, List<String> llaves) {
    if (mapa == null) return null;

    for (final llave in llaves) {
      if (!mapa.containsKey(llave)) continue;

      final valor = mapa[llave];

      if (valor == null) continue;

      if (valor is int) return valor;

      if (valor is double) return valor.round();

      final convertido = int.tryParse(valor.toString());

      if (convertido != null) return convertido;
    }

    return null;
  }

  double? doubleDesdeMapa(Map<String, dynamic>? mapa, List<String> llaves) {
    if (mapa == null) return null;

    for (final llave in llaves) {
      if (!mapa.containsKey(llave)) continue;

      final valor = mapa[llave];

      if (valor == null) continue;

      if (valor is double) return valor;

      if (valor is int) return valor.toDouble();

      final convertido = double.tryParse(valor.toString());

      if (convertido != null) return convertido;
    }

    return null;
  }

  bool boolDesdeMapa(Map<String, dynamic>? mapa, List<String> llaves) {
    if (mapa == null) return false;

    for (final llave in llaves) {
      if (!mapa.containsKey(llave)) continue;

      final valor = mapa[llave];

      if (valor is bool) return valor;

      final texto = valor.toString().trim().toLowerCase();

      if (texto == '1' ||
          texto == 'true' ||
          texto == 'si' ||
          texto == 'sí' ||
          texto == 'maximo' ||
          texto == 'máximo') {
        return true;
      }
    }

    return false;
  }

  bool boolDesdeValor(dynamic valor, bool fallback) {
    if (valor == null) return fallback;

    if (valor is bool) return valor;

    if (valor is int) return valor == 1;

    if (valor is double) return valor.round() == 1;

    final texto = valor.toString().trim().toLowerCase();

    if (texto == '1' ||
        texto == 'true' ||
        texto == 'si' ||
        texto == 'sí' ||
        texto == 'activo' ||
        texto == 'activa' ||
        texto == 'completada' ||
        texto == 'completado') {
      return true;
    }

    if (texto == '0' ||
        texto == 'false' ||
        texto == 'no' ||
        texto == 'inactivo' ||
        texto == 'inactiva' ||
        texto == 'pendiente' ||
        texto == 'pausado' ||
        texto == 'pausada') {
      return false;
    }

    return fallback;
  }

  DateTime? convertirFecha(dynamic valor) {
    if (valor == null) return null;

    if (valor is DateTime) {
      return valor;
    }

    final textoOriginal = valor.toString().trim();

    if (textoOriginal.isEmpty) return null;

    final textoLimpio = textoOriginal
        .replaceAll('T', ' ')
        .replaceAll(RegExp(r'\.\d+'), '')
        .replaceAll(RegExp(r'Z$', caseSensitive: false), '')
        .replaceAll(RegExp(r'([+-]\d{2}:?\d{2})$'), '')
        .trim();

    final regex = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})(?:\s+(\d{1,2}):(\d{2})(?::(\d{2}))?)?$',
    );

    final match = regex.firstMatch(textoLimpio);

    if (match == null) {
      return DateTime.tryParse(textoOriginal);
    }

    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final hour = int.tryParse(match.group(4) ?? '0') ?? 0;
    final minute = int.tryParse(match.group(5) ?? '0') ?? 0;
    final second = int.tryParse(match.group(6) ?? '0') ?? 0;

    return DateTime(year, month, day, hour, minute, second);
  }

  DateTime obtenerAhoraActual() {
    if (horaServidorBase == null || horaDispositivoBase == null) {
      return DateTime.now();
    }

    final diferencia = DateTime.now().difference(horaDispositivoBase!);

    return horaServidorBase!.add(diferencia);
  }

  DateTime? obtenerHoraServidorDesdeResponse(dynamic response) {
    if (response is! Map<String, dynamic>) return null;

    final posiblesLlaves = [
      'server_time',
      'serverTime',
      'hora_servidor',
      'horaServidor',
      'fecha_servidor',
      'fechaServidor',
      'now',
      'timestamp',
    ];

    for (final llave in posiblesLlaves) {
      final fecha = convertirFecha(response[llave]);

      if (fecha != null) {
        return fecha;
      }
    }

    final meta = response['meta'];

    if (meta is Map<String, dynamic>) {
      for (final llave in posiblesLlaves) {
        final fecha = convertirFecha(meta[llave]);

        if (fecha != null) {
          return fecha;
        }
      }
    }

    return null;
  }

  String? obtenerZonaHorariaServidorDesdeResponse(dynamic response) {
    if (response is! Map<String, dynamic>) return null;

    final valorDirecto = response['server_timezone'] ??
        response['serverTimezone'] ??
        response['zona_horaria_servidor'] ??
        response['zonaHorariaServidor'] ??
        response['timezone'];

    if (valorDirecto != null && valorDirecto.toString().trim().isNotEmpty) {
      return valorDirecto.toString().trim();
    }

    final meta = response['meta'];

    if (meta is Map<String, dynamic>) {
      final valorMeta = meta['server_timezone'] ??
          meta['serverTimezone'] ??
          meta['zona_horaria_servidor'] ??
          meta['zonaHorariaServidor'] ??
          meta['timezone'];

      if (valorMeta != null && valorMeta.toString().trim().isNotEmpty) {
        return valorMeta.toString().trim();
      }
    }

    return null;
  }

  void sincronizarHoraServidorDesdeResponse(dynamic response) {
    final fechaServidor = obtenerHoraServidorDesdeResponse(response);

    if (fechaServidor == null) return;

    horaServidorBase = fechaServidor;
    horaDispositivoBase = DateTime.now();
    zonaHorariaServidor = obtenerZonaHorariaServidorDesdeResponse(response);
    usandoHoraServidor = true;
    ahoraTick = obtenerAhoraActual();
  }

  DateTime? obtenerFechaReferencia(
    Map<String, dynamic> item,
    List<String> llaves,
  ) {
    for (final llave in llaves) {
      final fecha = convertirFecha(item[llave]);

      if (fecha != null) {
        return fecha;
      }
    }

    return null;
  }

  bool fechaDentroDeHoras(DateTime? fecha, int horas) {
    if (fecha == null) return false;

    final diferencia = ahoraTick.difference(fecha);

    return diferencia.inMilliseconds >= 0 &&
        diferencia.inHours < horas;
  }

  String obtenerFechaKey(DateTime fecha) {
    final year = fecha.year.toString().padLeft(4, '0');
    final month = fecha.month.toString().padLeft(2, '0');
    final day = fecha.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  bool esMismaFecha(DateTime? fechaA, DateTime? fechaB) {
    if (fechaA == null || fechaB == null) return false;

    return obtenerFechaKey(fechaA) == obtenerFechaKey(fechaB);
  }

  String? formatearHora(DateTime? fecha) {
    if (fecha == null) return null;

    final horas = fecha.hour.toString().padLeft(2, '0');
    final minutos = fecha.minute.toString().padLeft(2, '0');

    return '$horas:$minutos';
  }

  String formatearFechaCorta(DateTime? fecha) {
    if (fecha == null) return '';

    final day = fecha.day.toString().padLeft(2, '0');
    final month = fecha.month.toString().padLeft(2, '0');

    return '$day/$month';
  }

  String formatearFechaHora(DateTime? fecha) {
    if (fecha == null) return '--/-- --:--';

    final fechaTexto = formatearFechaCorta(fecha);
    final horaTexto = formatearHora(fecha) ?? '--:--';

    return '$fechaTexto $horaTexto';
  }

  String? formatearFechaApi(DateTime? fecha) {
    if (fecha == null) return null;

    final year = fecha.year.toString().padLeft(4, '0');
    final month = fecha.month.toString().padLeft(2, '0');
    final day = fecha.day.toString().padLeft(2, '0');
    final hour = fecha.hour.toString().padLeft(2, '0');
    final minute = fecha.minute.toString().padLeft(2, '0');
    final second = fecha.second.toString().padLeft(2, '0');

    return '$year-$month-$day $hour:$minute:$second';
  }

  String formatearCuentaRegresiva(
    DateTime? fechaObjetivo, [
    DateTime? fechaActual,
  ]) {
    if (fechaObjetivo == null) return '';

    final actual = fechaActual ?? obtenerAhoraActual();
    final diferencia = fechaObjetivo.difference(actual);

    if (diferencia.inMilliseconds <= 0) {
      return 'Ya abrió';
    }

    final horas = diferencia.inHours;
    final minutos = diferencia.inMinutes.remainder(60);

    return '${horas.toString().padLeft(2, '0')}:${minutos.toString().padLeft(2, '0')} h';
  }

  Color obtenerColorPorTipo(dynamic tipo) {
    final texto = (tipo ?? '').toString().toLowerCase();
    int total = 0;

    for (int i = 0; i < texto.length; i++) {
      total += texto.codeUnitAt(i);
    }

    return coloresTipos[total % coloresTipos.length];
  }

  IconData obtenerIconoPorTipo(dynamic tipo) {
    final texto = (tipo ?? '').toString().toLowerCase();

    if (texto.contains('vida') || texto.contains('diaria')) {
      return Icons.home_outlined;
    }

    if (texto.contains('escuela') || texto.contains('estudio')) {
      return Icons.school_outlined;
    }

    if (texto.contains('trabajo')) {
      return Icons.work_outline;
    }

    if (texto.contains('salud')) {
      return Icons.favorite_border;
    }

    if (texto.contains('casa')) {
      return Icons.construction_outlined;
    }

    return Icons.flag_outlined;
  }

  String normalizarEstatus(dynamic valor) {
    return (valor ?? '').toString().trim().toLowerCase();
  }

  bool estatusEsTerminado(dynamic valor) {
    final estatus = normalizarEstatus(valor);

    return estatus == 'completada' ||
        estatus == 'completado' ||
        estatus == 'terminada' ||
        estatus == 'terminado' ||
        estatus == 'finalizada' ||
        estatus == 'finalizado';
  }

  bool estatusEsNoCumplido(dynamic valor) {
    final estatus = normalizarEstatus(valor);

    return estatus == 'no_cumplida' ||
        estatus == 'no cumplida' ||
        estatus == 'no_cumplido' ||
        estatus == 'no cumplido' ||
        estatus == 'fallida' ||
        estatus == 'vencida';
  }

  bool estatusEsPendiente(dynamic valor) {
    final estatus = normalizarEstatus(valor);

    return estatus.isEmpty ||
        estatus == 'pendiente' ||
        estatus == 'activa' ||
        estatus == 'activo';
  }

  String obtenerEstadoTiempo(
    Map<String, dynamic> actividad,
    DateTime? fechaInicio,
    DateTime? fechaFin, [
    DateTime? ahora,
  ]) {
    final actual = ahora ?? obtenerAhoraActual();
    final estatus = actividad['estatus'];

    if (estatusEsTerminado(estatus)) return 'completada';
    if (estatusEsNoCumplido(estatus)) return 'no_cumplida';

    if (fechaInicio == null) return 'sin_fecha';

    if (fechaInicio.isAfter(actual)) {
      final diferencia = fechaInicio.difference(actual).inMilliseconds;

      if (diferencia <= veinticuatroHorasMs) {
        return 'por_abrir';
      }

      return 'futura';
    }

    if (fechaFin == null) {
      return 'atrasada';
    }

    DateTime fechaFinNormalizada = fechaFin;

    if (fechaFinNormalizada.isBefore(fechaInicio) ||
        fechaFinNormalizada.isAtSameMomentAs(fechaInicio)) {
      fechaFinNormalizada = fechaFinNormalizada.add(const Duration(days: 1));
    }

    final limiteParaCumplir = fechaFinNormalizada.add(tiempoExtraParaCumplir);

    if (actual.isBefore(limiteParaCumplir)) {
      return 'en_proceso';
    }

    return 'vencida';
  }

  DateTime? obtenerLimiteParaCumplir(
    DateTime? fechaInicio,
    DateTime? fechaFin,
  ) {
    if (fechaInicio == null || fechaFin == null) return null;

    DateTime fechaFinNormalizada = fechaFin;

    if (fechaFinNormalizada.isBefore(fechaInicio) ||
        fechaFinNormalizada.isAtSameMomentAs(fechaInicio)) {
      fechaFinNormalizada = fechaFinNormalizada.add(const Duration(days: 1));
    }

    return fechaFinNormalizada.add(tiempoExtraParaCumplir);
  }

  Map<String, dynamic> mapearActividadAMision(Map<String, dynamic> actividad) {
    final fechaInicio = convertirFecha(actividad['fecha_inicio']);
    final fechaFin = convertirFecha(actividad['fecha_fin']);
    final estadoTiempo = obtenerEstadoTiempo(
      actividad,
      fechaInicio,
      fechaFin,
      ahoraTick,
    );
    final fechaLimiteCumplimiento = obtenerLimiteParaCumplir(
      fechaInicio,
      fechaFin,
    );

    final valorExp = toInt(actividad['valor_exp'], 0);
    final estatus = actividad['estatus'];

    return {
      ...actividad,
      'titulo': actividad['nombre'],
      'categoria': actividad['tipo'] ?? 'Sin categoría',
      'xp': valorExp,
      'color': obtenerColorPorTipo(actividad['tipo']),
      'icono': obtenerIconoPorTipo(actividad['tipo']),
      'completada': estatusEsTerminado(estatus),
      'noCumplida': estatusEsNoCumplido(estatus),
      'fechaInicio': fechaInicio,
      'fechaFin': fechaFin,
      'fechaInicioNotificacion': fechaInicio,
      'fechaExpiracion': fechaLimiteCumplimiento,
      'fechaLimiteCumplimiento': fechaLimiteCumplimiento,
      'fechaInicioTexto': formatearFechaHora(fechaInicio),
      'fechaFinTexto': formatearFechaHora(fechaFin),
      'fechaLimiteTexto': formatearFechaHora(fechaLimiteCumplimiento),
      'fechaCorta': formatearFechaCorta(fechaInicio),
      'horaInicio': formatearHora(fechaInicio),
      'horaFinal': formatearHora(fechaFin),
      'vencida': estadoTiempo == 'vencida',
      'atrasada': estadoTiempo == 'atrasada',
      'enProceso': estadoTiempo == 'en_proceso',
      'porAbrir': estadoTiempo == 'por_abrir',
      'futura': estadoTiempo == 'futura',
      'estadoTiempo': estadoTiempo,
      'cuentaRegresiva': estadoTiempo == 'por_abrir' || estadoTiempo == 'futura'
          ? formatearCuentaRegresiva(fechaInicio, ahoraTick)
          : '',
      'penalizacion': (valorExp / 2).ceil(),
    };
  }

  List<Map<String, dynamic>> ordenarMisiones(List<Map<String, dynamic>> lista) {
    final pesoEstado = {
      'vencida': 1,
      'no_cumplida': 2,
      'atrasada': 3,
      'en_proceso': 4,
      'activa': 5,
      'por_abrir': 6,
      'futura': 7,
      'completada': 8,
      'sin_fecha': 9,
    };

    final copia = [...lista];

    copia.sort((a, b) {
      final pesoA = pesoEstado[a['estadoTiempo']] ?? 99;
      final pesoB = pesoEstado[b['estadoTiempo']] ?? 99;

      if (pesoA != pesoB) {
        return pesoA.compareTo(pesoB);
      }

      final fechaA = a['fechaFin'];
      final fechaB = b['fechaFin'];

      final tiempoA = fechaA is DateTime ? fechaA.millisecondsSinceEpoch : 0;
      final tiempoB = fechaB is DateTime ? fechaB.millisecondsSinceEpoch : 0;

      return tiempoA.compareTo(tiempoB);
    });

    return copia;
  }

  List<Map<String, dynamic>> obtenerMisionesParaDashboard(
    List<Map<String, dynamic>> actividades,
  ) {
    final mapeadas = actividades.map(mapearActividadAMision).toList();

    return ordenarMisiones(mapeadas);
  }

  List<Map<String, dynamic>> recalcularCuentasRegresivas(
    List<Map<String, dynamic>> misionesActuales,
  ) {
    final actualizadas = misionesActuales.map((mision) {
      final fechaInicio = convertirFecha(mision['fecha_inicio']);
      final fechaFin = convertirFecha(mision['fecha_fin']);

      final estadoTiempo = obtenerEstadoTiempo(
        mision,
        fechaInicio,
        fechaFin,
        ahoraTick,
      );
      final fechaLimiteCumplimiento = obtenerLimiteParaCumplir(
        fechaInicio,
        fechaFin,
      );

      return {
        ...mision,
        'fechaInicio': fechaInicio,
        'fechaFin': fechaFin,
        'fechaInicioNotificacion': fechaInicio,
        'fechaExpiracion': fechaLimiteCumplimiento,
        'fechaLimiteCumplimiento': fechaLimiteCumplimiento,
        'fechaInicioTexto': formatearFechaHora(fechaInicio),
        'fechaFinTexto': formatearFechaHora(fechaFin),
        'fechaLimiteTexto': formatearFechaHora(fechaLimiteCumplimiento),
        'estadoTiempo': estadoTiempo,
        'vencida': estadoTiempo == 'vencida',
        'atrasada': estadoTiempo == 'atrasada',
        'enProceso': estadoTiempo == 'en_proceso',
        'porAbrir': estadoTiempo == 'por_abrir',
        'futura': estadoTiempo == 'futura',
        'cuentaRegresiva': estadoTiempo == 'por_abrir' || estadoTiempo == 'futura'
            ? formatearCuentaRegresiva(fechaInicio, ahoraTick)
            : '',
      };
    }).toList();

    return ordenarMisiones(actualizadas);
  }

  Future<void> sincronizarNotificacionesMisiones(
    List<Map<String, dynamic>> misionesDashboard,
  ) async {
    try {
      for (final mision in misionesDashboard) {
        final idMision = mision['id'] ??
            mision['id_tarea'] ??
            mision['idActividad'] ??
            mision['id_actividad'];

        if (idMision == null) {
          continue;
        }

        final estadoTiempo = mision['estadoTiempo']?.toString() ?? '';
        final estatus = mision['estatus'];

        final debeCancelar = estatusEsTerminado(estatus) ||
            estatusEsNoCumplido(estatus) ||
            estadoTiempo == 'completada' ||
            estadoTiempo == 'no_cumplida' ||
            estadoTiempo == 'vencida';

        if (debeCancelar) {
          await NotificacionesTareas.cancelarNotificacionesTarea(idMision);
          continue;
        }

        final debeProgramar = estadoTiempo == 'por_abrir' ||
            estadoTiempo == 'futura' ||
            estadoTiempo == 'en_proceso' ||
            estadoTiempo == 'atrasada' ||
            estadoTiempo == 'sin_fecha';

        if (!debeProgramar) {
          continue;
        }

        await NotificacionesTareas.programarNotificacionesTarea(mision);
      }
    } catch (error) {
      debugPrint('Error sincronizando notificaciones del dashboard: $error');
    }
  }

  bool esPendienteFiltro(Map<String, dynamic> mision) {
    final estado = mision['estadoTiempo']?.toString();

    if (!estatusEsPendiente(mision['estatus'])) return false;

    return estado == 'activa' ||
        estado == 'atrasada' ||
        estado == 'en_proceso' ||
        estado == 'sin_fecha';
  }

  bool esProximaFiltro(Map<String, dynamic> mision) {
    final estado = mision['estadoTiempo']?.toString();

    if (!estatusEsPendiente(mision['estatus'])) return false;

    return estado == 'por_abrir' || estado == 'futura';
  }

  bool esVencidaFiltro(Map<String, dynamic> mision) {
    final estado = mision['estadoTiempo']?.toString();

    if (estado == 'vencida') {
      return true;
    }

    if (estado == 'no_cumplida' || mision['noCumplida'] == true) {
      final fechaReferencia = obtenerFechaReferencia(
        mision,
        [
          'fecha_no_cumplida',
          'fechaLimiteCumplimiento',
          'fecha_cierre',
          'fecha_actualizacion',
          'updated_at',
          'fecha_fin',
          'fecha_inicio',
        ],
      );

      return fechaDentroDeHoras(fechaReferencia, 24);
    }

    return false;
  }

  bool esTerminadaFiltro(Map<String, dynamic> mision) {
    if (mision['completada'] != true && !estatusEsTerminado(mision['estatus'])) {
      return false;
    }

    // El servidor marca las que se terminaron hoy (hora de México).
    if (mision['terminada_hoy'] == true) return true;

    final fechaCompletada = convertirFecha(mision['fecha_completada']);

    // Se quedan en la lista solo el día en que las terminaste.
    return esMismaFecha(fechaCompletada, ahoraTick);
  }

  String obtenerTipoMision(Map<String, dynamic> mision) {
    final valor = mision['tipo'] ?? mision['categoria'] ?? 'Sin categoría';
    final texto = valor.toString().trim();

    if (texto.isEmpty) {
      return 'Sin categoría';
    }

    return texto;
  }

  List<String> get tiposMisionesDisponibles {
    final tipos = <String>{};

    for (final mision in misiones) {
      tipos.add(obtenerTipoMision(mision));
    }

    final lista = tipos.toList();

    lista.sort((a, b) {
      return a.toLowerCase().compareTo(b.toLowerCase());
    });

    return lista;
  }

  bool coincideFiltroTipoMision(Map<String, dynamic> mision) {
    if (filtroTipoMision == filtroTodosTipos ||
        !tiposMisionesDisponibles.contains(filtroTipoMision)) {
      return true;
    }

    return obtenerTipoMision(mision).toLowerCase() ==
        filtroTipoMision.toLowerCase();
  }

  List<Map<String, dynamic>> obtenerMisionesPorEstado(String filtro) {
    if (filtro == 'proximas') {
      return misiones.where(esProximaFiltro).toList();
    }

    if (filtro == 'vencidas') {
      return misiones.where(esVencidaFiltro).toList();
    }

    if (filtro == 'terminadas') {
      return misiones.where(esTerminadaFiltro).toList();
    }

    return misiones.where(esPendienteFiltro).toList();
  }

  List<Map<String, dynamic>> ordenarTerminadasPorProximidadAFin(
    List<Map<String, dynamic>> lista,
  ) {
    final copia = [...lista];

    copia.sort((a, b) {
      final fechaA = convertirFecha(a['fecha_completada']);
      final fechaB = convertirFecha(b['fecha_completada']);
      final tiempoA = fechaA?.millisecondsSinceEpoch ?? 0;
      final tiempoB = fechaB?.millisecondsSinceEpoch ?? 0;

      return tiempoB.compareTo(tiempoA);
    });

    return copia;
  }

  Map<String, dynamic> mapearMisionDiariaHoyAMisionDashboard(
    Map<String, dynamic> mision,
  ) {
    final completada = boolDesdeValor(mision['completada_hoy'], false);
    final valorExp = toInt(mision['valor_exp'] ?? mision['exp_value'], 0);
    final hora = mision['hora']?.toString() ?? '08:00';
    final dias = mision['dias'];

    String textoDias() {
      if (dias is List) {
        final lista = dias.map((item) => item.toString()).toList();

        if (lista.length == 7) return 'Todos los días';

        if (lista.length == 5 &&
            lista.contains('L') &&
            lista.contains('M') &&
            lista.contains('MI') &&
            lista.contains('J') &&
            lista.contains('V')) {
          return 'Lunes a viernes';
        }

        if (lista.length == 2 && lista.contains('S') && lista.contains('D')) {
          return 'Fin de semana';
        }

        return lista.join(', ');
      }

      final texto = dias?.toString().trim() ?? '';

      if (texto.isEmpty) return 'Hoy';

      return texto;
    }

    return {
      ...mision,
      'esDiaria': true,
      'titulo': mision['nombre'] ?? 'Misión diaria',
      'categoria': 'Vida diaria',
      'tipo': 'Vida diaria',
      'xp': valorExp,
      'valor_exp': valorExp,
      'color': tema.exito,
      'icono': Icons.repeat_on_outlined,
      'estatus': completada ? 'completada' : 'pendiente',
      'completada': completada,
      'noCumplida': false,
      'fechaInicio': null,
      'fechaFin': null,
      'fechaInicioTexto': 'Hoy $hora',
      'fechaFinTexto': textoDias(),
      'fechaLimiteTexto': '',
      'fechaCorta': 'Hoy',
      'horaInicio': hora,
      'horaFinal': null,
      'vencida': false,
      'atrasada': false,
      'enProceso': false,
      'porAbrir': false,
      'futura': false,
      'estadoTiempo': completada ? 'completada' : 'activa',
      'cuentaRegresiva': '',
      'penalizacion': 0,
    };
  }

  int? obtenerOrdenPrioridad(dynamic valor) {
    if (valor == null) return null;

    final numero = int.tryParse(valor.toString().trim());
    if (numero == null || numero < 1) return null;

    return numero;
  }

  List<Map<String, dynamic>> get misionesPorPrioridad {
    final lista = misiones.where((mision) {
      if (!estatusEsPendiente(mision['estatus'])) return false;
      if (mision['completada'] == true || mision['noCumplida'] == true) return false;
      // La lista de prioridades siempre se muestra completa para poder reordenarla.
      return obtenerOrdenPrioridad(mision['orden_prioridad']) != null;
    }).toList();

    lista.sort((a, b) {
      final prioridadA = obtenerOrdenPrioridad(a['orden_prioridad']) ?? 999999;
      final prioridadB = obtenerOrdenPrioridad(b['orden_prioridad']) ?? 999999;
      if (prioridadA != prioridadB) return prioridadA.compareTo(prioridadB);

      final fechaA = a['fechaFin'] is DateTime
          ? a['fechaFin'] as DateTime
          : convertirFecha(a['fecha_fin']);
      final fechaB = b['fechaFin'] is DateTime
          ? b['fechaFin'] as DateTime
          : convertirFecha(b['fecha_fin']);

      final tiempoA = fechaA?.millisecondsSinceEpoch ?? 4503599627370496;
      final tiempoB = fechaB?.millisecondsSinceEpoch ?? 4503599627370496;
      return tiempoA.compareTo(tiempoB);
    });

    return lista;
  }
  // ============================================================
  // CARGA DE DATOS
  // ============================================================

  /// Recarga todo el tablero. Se llama al abrir, después de cada acción y con el botón de recarga.
  Future<void> recargarTodo() async {
    if (recargando) {
      recargaPendiente = true;
      return;
    }

    if (mounted) {
      setState(() {
        recargando = true;
      });
    }

    try {
      await procesarVencidasEnBackend();

      await Future.wait([
        cargarNivelUsuario(),
        cargarMisionesDiariasHoy(),
        cargarMisionesDelDia(),
        cargarResumen(),
        cargarMascota(),
      ]);
    } finally {
      if (mounted) {
        setState(() {
          recargando = false;
          cargaInicialHecha = true;
        });
      }

      if (recargaPendiente && mounted) {
        recargaPendiente = false;
        await recargarTodo();
      }
    }
  }

  Future<void> guardarUsuarioEnStorage(Map<String, dynamic> datos) async {
    try {
      await StorageService.setItem('usuario', jsonEncode(datos));
    } catch (_) {}
  }

  Map<String, dynamic>? leerNivelInfo(Map<String, dynamic> response) {
    final raw = response['nivel_info'] ??
        response['nivelInfo'] ??
        response['info_nivel'] ??
        response['nivel_actual_info'];

    return raw is Map ? Map<String, dynamic>.from(raw) : null;
  }

  void aplicarUsuarioDeRespuesta(dynamic response) {
    if (response is! Map) return;

    final usuarioRaw = response['usuario'];
    final info = leerNivelInfo(Map<String, dynamic>.from(response));

    if (!mounted) return;

    setState(() {
      if (usuarioRaw is Map) {
        usuario = Map<String, dynamic>.from(usuarioRaw);
        xpTotal = toInt(usuario?['exp'], xpTotal);
        nivelActual = toInt(usuario?['nivel'], nivelActual);
      }

      if (info != null) {
        nivelInfo = info;
      }
    });
  }

  Future<void> cargarNivelUsuario() async {
    try {
      final response = await ApiService.get('/auth/nivel');

      if (response is! Map<String, dynamic>) return;

      sincronizarHoraServidorDesdeResponse(response);
      aplicarUsuarioDeRespuesta(response);

      if (response['usuario'] is Map) {
        await guardarUsuarioEnStorage(Map<String, dynamic>.from(response['usuario']));
      }
    } catch (error) {
      debugPrint('Error al cargar nivel: $error');
    }
  }

  Future<void> procesarVencidasEnBackend() async {
    try {
      await ApiService.post('/actividades/procesar-vencidas');
    } catch (error) {
      debugPrint('Error al procesar vencidas: $error');
    }
  }

  Future<void> cargarMisionesDelDia() async {
    try {
      if (mounted) {
        setState(() {
          cargandoMisiones = true;
        });
      }

      final response = await ApiService.get('/actividades');

      sincronizarHoraServidorDesdeResponse(response);

      List<dynamic> actividadesRaw = [];

      if (response is Map<String, dynamic> && response['actividades'] is List) {
        actividadesRaw = response['actividades'] as List;
      }

      final actividades = actividadesRaw
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      final misionesDashboard = obtenerMisionesParaDashboard(actividades);

      if (!mounted) return;

      setState(() {
        misiones = misionesDashboard;
      });

      sincronizarNotificacionesMisiones(misionesDashboard);
    } catch (error) {
      if (!mounted) return;

      mostrarAviso(
        limpiarError(error, 'No se pudieron cargar las misiones.'),
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          cargandoMisiones = false;
        });
      }
    }
  }

  Map<String, dynamic> normalizarMisionDiariaHoy(Map<String, dynamic> item) {
    return {
      'id': item['id'],
      'nombre': item['nombre'] ?? item['name'] ?? 'Misión diaria',
      'descripcion': item['descripcion'] ?? item['description'],
      'dias': item['dias'] ?? item['repeat_days'] ?? [],
      'hora': item['hora'] ?? item['scheduled_time'] ?? '08:00',
      'prioridad': item['prioridad'] ?? item['priority'] ?? 'media',
      'valor_exp': toInt(item['valor_exp'] ?? item['exp_value'], 0),
      'activa': boolDesdeValor(item['activa'] ?? item['is_active'], true),
      'completada_hoy': boolDesdeValor(
        item['completada_hoy'] ?? item['completed_today'],
        false,
      ),
      'completed_at': item['completed_at'],
      'exp_awarded': item['exp_awarded'],
    };
  }

  Future<void> cargarMisionesDiariasHoy() async {
    try {
      if (mounted) {
        setState(() {
          cargandoMisionesDiarias = true;
        });
      }

      final response = await ApiService.get('/actividades/diarias/hoy');

      sincronizarHoraServidorDesdeResponse(response);

      List<dynamic> actividadesRaw = [];

      if (response is Map<String, dynamic> && response['actividades'] is List) {
        actividadesRaw = response['actividades'] as List;
      }

      final actividades = actividadesRaw
          .whereType<Map>()
          .map((item) => normalizarMisionDiariaHoy(Map<String, dynamic>.from(item)))
          .toList();

      if (!mounted) return;

      setState(() {
        misionesDiariasHoy = actividades;
      });
    } catch (error) {
      debugPrint('Error al cargar misiones diarias de hoy: $error');
    } finally {
      if (mounted) {
        setState(() {
          cargandoMisionesDiarias = false;
        });
      }
    }
  }

  Future<void> cargarResumen() async {
    try {
      final response = await ApiService.get('/actividades/resumen');

      if (response is Map && mounted) {
        setState(() {
          resumen = Map<String, dynamic>.from(response);
        });
      }
    } catch (error) {
      debugPrint('Error al cargar resumen: $error');
    }
  }

  Future<void> cargarMascota() async {
    try {
      final response = await ApiService.get('/mascota');

      if (response is Map && mounted) {
        setState(() {
          mascotaInfo = Map<String, dynamic>.from(response);
        });
      }
    } catch (error) {
      debugPrint('Error al cargar mascota: $error');
    }
  }

  // ============================================================
  // ACCIONES
  // ============================================================

  int submisionesPendientes(Map<String, dynamic> mision) {
    final total = toInt(mision['submisiones_total'], 0);
    final hechas = toInt(mision['submisiones_completadas'], 0);
    return math.max(0, total - hechas);
  }

  bool puedeCompletar(Map<String, dynamic> mision) {
    if (mision['esDiaria'] == true) {
      return !boolDesdeValor(mision['completada_hoy'], false);
    }

    if (!estatusEsPendiente(mision['estatus'])) return false;

    final estado = mision['estadoTiempo']?.toString();

    return estado != 'por_abrir' && estado != 'futura' && estado != 'vencida';
  }

  String textoXpGanada(dynamic response, int fallback) {
    if (response is! Map) return '+$fallback XP';

    final xp = toInt(response['exp_ganada'], fallback);
    final bono = toInt(response['bono_mascota_porcentaje'], 0);

    return bono > 0 ? '+$xp XP (incluye +$bono% de tu mascota)' : '+$xp XP';
  }

  Future<void> completarMision(Map<String, dynamic> mision) async {
    if (mision['esDiaria'] == true) {
      await completarMisionDiariaHoy(mision);
      return;
    }

    if (!puedeCompletar(mision)) return;

    // Si tiene submisiones pendientes, primero hay que terminarlas.
    if (submisionesPendientes(mision) > 0) {
      await abrirDetalle(mision);
      return;
    }

    final id = toInt(mision['id'], 0);

    try {
      setState(() {
        idMisionAccionando = id;
      });

      final response = await ApiService.put('/actividades/$id/completar');

      await NotificacionesTareas.cancelarNotificacionesTarea(mision['id']);

      aplicarUsuarioDeRespuesta(response);

      if (!mounted) return;

      mascotaKey.currentState?.reaccionar(ExpresionMascota.feliz);
      mostrarAviso(
        'Misión completada: ${textoXpGanada(response, toInt(mision['valor_exp'], 0))}',
      );

      if (response is Map && response['subio_nivel'] == true) {
        mostrarAnimacionLevelUp();
      }
    } catch (error) {
      if (!mounted) return;

      mostrarAviso(
        limpiarError(error, 'No se pudo completar la misión.'),
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          idMisionAccionando = null;
        });
      }

      await recargarTodo();
    }
  }

  Future<void> completarMisionDiariaHoy(Map<String, dynamic> mision) async {
    if (boolDesdeValor(mision['completada_hoy'], false)) return;

    final id = mision['id'];
    if (id == null) return;

    try {
      setState(() {
        idMisionDiariaAccionando = toInt(id, 0);
      });

      final response = await ApiService.put('/actividades/diarias/$id/completar-hoy');

      sincronizarHoraServidorDesdeResponse(response);
      aplicarUsuarioDeRespuesta(response);

      if (!mounted) return;

      mascotaKey.currentState?.reaccionar(ExpresionMascota.feliz);
      mostrarAviso(
        'Vida diaria cumplida: ${textoXpGanada(response, toInt(mision['valor_exp'], 0))}',
      );

      if (response is Map && response['subio_nivel'] == true) {
        mostrarAnimacionLevelUp();
      }
    } catch (error) {
      if (!mounted) return;

      mostrarAviso(
        limpiarError(error, 'No se pudo completar la misión diaria.'),
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          idMisionDiariaAccionando = null;
        });
      }

      await recargarTodo();
    }
  }

  Future<void> abrirDetalle(Map<String, dynamic> mision) async {
    if (mision['esDiaria'] == true) return;

    final datos = Map<String, dynamic>.from(mision)
      ..['puedeCompletar'] = puedeCompletar(mision);

    final resultado = await abrirDetalleMision(context, datos);

    if (!mounted) return;

    if (resultado == 'completar') {
      await completarMision({
        ...mision,
        'submisiones_total': 0,
        'submisiones_completadas': 0,
      });
      return;
    }

    await recargarTodo();
  }

  Future<DateTime?> elegirFechaHora(DateTime inicial) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (fecha == null || !mounted) return null;

    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(inicial),
    );

    if (hora == null) return null;

    return DateTime(fecha.year, fecha.month, fecha.day, hora.hour, hora.minute);
  }

  Future<void> cambiarFechaTerminado(Map<String, dynamic> mision) async {
    if (mision['esDiaria'] == true) return;

    final id = mision['id'];
    if (id == null) return;

    final cierreActual = convertirFecha(mision['fecha_fin']) ?? obtenerAhoraActual();
    final fechaInicio = convertirFecha(mision['fecha_inicio']);
    final nuevaFecha = await elegirFechaHora(cierreActual);

    if (nuevaFecha == null || !mounted) return;

    if (fechaInicio != null && nuevaFecha.isBefore(fechaInicio)) {
      mostrarAviso(
        'La fecha de terminado no puede quedar antes de la fecha de inicio.',
        error: true,
      );
      return;
    }

    try {
      await ApiService.put(
        '/actividades/$id/cierre',
        {'fecha_fin': formatearFechaApi(nuevaFecha)},
      );

      if (!mounted) return;

      mostrarAviso('Nueva fecha de terminado: ${formatearFechaHora(nuevaFecha)}');
    } catch (error) {
      if (!mounted) return;

      mostrarAviso(
        limpiarError(error, 'No se pudo cambiar la fecha de terminado.'),
        error: true,
      );
    } finally {
      await recargarTodo();
    }
  }

  Future<void> guardarOrdenPrioridad(Map<String, dynamic> mision, int? valor) async {
    final id = mision['id'];
    if (id == null) return;

    try {
      await ApiService.put(
        '/actividades/$id/orden-prioridad',
        {'orden_prioridad': valor},
      );

      if (!mounted) return;

      mostrarAviso(
        valor == null
            ? 'Se quitó de tus prioridades.'
            : 'Agregada a prioridades en el lugar #$valor.',
      );
    } catch (error) {
      if (!mounted) return;

      mostrarAviso(
        limpiarError(error, 'No se pudo actualizar la prioridad.'),
        error: true,
      );
    } finally {
      await recargarTodo();
    }
  }

  Future<void> abrirModalOrdenPrioridad(Map<String, dynamic> mision) async {
    if (mision['esDiaria'] == true) return;

    final prioridadActual = obtenerOrdenPrioridad(mision['orden_prioridad']);
    final siguienteLugar = misionesPorPrioridad.length + 1;
    final controller = TextEditingController(
      text: (prioridadActual ?? siguienteLugar).toString(),
    );

    final numero = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        String? errorTexto;

        return StatefulBuilder(
          builder: (context, setLocalState) {
            void guardar() {
              final valor = int.tryParse(controller.text.trim());

              if (valor == null || valor < 1) {
                setLocalState(() {
                  errorTexto = 'Escribe un número desde 1.';
                });
                return;
              }

              Navigator.pop(dialogContext, valor);
            }

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: Text(
                prioridadActual == null
                    ? 'Agregar a prioridades'
                    : 'Cambiar prioridad #$prioridadActual',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              content: SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${mision['titulo'] ?? mision['nombre'] ?? 'Misión'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Noche.tarjetaTextoSuave,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: controller,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      onSubmitted: (_) => guardar(),
                      decoration: InputDecoration(
                        labelText: 'Lugar en la lista',
                        prefixIcon: const Icon(Icons.format_list_numbered_rounded),
                        errorText: errorTexto,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '1 es lo que harás primero. Después puedes reacomodarlas arrastrando en la pestaña Prioridades.',
                      style: TextStyle(
                        color: Noche.tarjetaTextoSuave,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Noche.moradoFuerte),
                  onPressed: guardar,
                  child: const Text(
                    'Guardar',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();

    if (numero == null || !mounted) return;

    await guardarOrdenPrioridad(mision, numero);
  }

  /// Arrastrar y soltar en la pestaña Prioridades.
  Future<void> reordenarPrioridades(int indiceViejo, int indiceNuevo) async {
    final lista = [...misionesPorPrioridad];

    if (indiceViejo < 0 || indiceViejo >= lista.length) return;

    int destino = indiceNuevo;
    if (destino > indiceViejo) destino -= 1;

    final movida = lista.removeAt(indiceViejo);
    lista.insert(math.min(math.max(destino, 0), lista.length), movida);

    // Se ve el cambio al instante; luego se guarda en el servidor.
    setState(() {
      for (int i = 0; i < lista.length; i++) {
        lista[i]['orden_prioridad'] = i + 1;
      }
    });

    try {
      await ApiService.put('/actividades/prioridades/reordenar', {
        'ids': lista.map((m) => toInt(m['id'], 0)).toList(),
      });
    } catch (error) {
      if (mounted) {
        mostrarAviso(
          limpiarError(error, 'No se pudo guardar el nuevo orden.'),
          error: true,
        );
      }
    } finally {
      await recargarTodo();
    }
  }

  void mostrarAnimacionLevelUp() {
    setState(() {
      mostrarLevelUp = true;
    });

    levelUpController.forward(from: 0);

    Future.delayed(const Duration(milliseconds: 1900), () async {
      if (!mounted) return;

      await levelUpController.reverse();

      if (!mounted) return;

      setState(() {
        mostrarLevelUp = false;
      });
    });
  }

  String limpiarError(Object error, String fallback) {
    String mensaje = error.toString();

    if (mensaje.startsWith('Exception: ')) {
      mensaje = mensaje.replaceFirst('Exception: ', '');
    }

    return mensaje.trim().isEmpty ? fallback : mensaje;
  }

  void mostrarAviso(String mensaje, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: error ? const Color(0xFFB91C1C) : const Color(0xFF312E81),
          duration: const Duration(seconds: 3),
          content: Row(
            children: [
              Icon(
                error ? Icons.error_outline : Icons.auto_awesome,
                color: error ? Colors.white : const Color(0xFFFDE68A),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  mensaje,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      );
  }

  void iniciarAnimacionConfirmLogout() {
    setState(() {
      mostrarConfirmLogout = true;
      cerrandoSesion = false;
    });

    logoutController.forward(from: 0);
  }

  Future<void> cancelarCerrarSesion() async {
    await logoutController.reverse();

    if (!mounted) return;

    setState(() {
      mostrarConfirmLogout = false;
      cerrandoSesion = false;
    });
  }

  Future<void> cerrarSesion() async {
    setState(() {
      cerrandoSesion = true;
    });

    logoutSpinController.repeat();

    try {
      await Future.delayed(const Duration(milliseconds: 800));
      await AuthService.logout();
    } catch (_) {}

    logoutSpinController.stop();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  Map<String, dynamic> get argumentosPantallas {
    return {
      'usuario': usuario,
      'xpTotal': xpTotal,
      'nivelActual': nivelActual,
      'nivelInfo': nivelInfo,
      'misiones': misiones,
      'temaId': tema.id,
      'tema': tema,
    };
  }

  /// Navega a otra sección y al regresar recarga todo.
  Future<void> navegar(String destino) async {
    final args = argumentosPantallas;

    switch (destino) {
      case 'inicio':
        if (scrollController.hasClients) {
          scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
          );
        }
        return;
      case 'misiones':
        await Navigator.pushNamed(context, '/misiones', arguments: args);
        break;
      case 'vida_diaria':
        await Navigator.push(
          context,
          MaterialPageRoute(
            settings: RouteSettings(arguments: args),
            builder: (context) => const ActivitisDashDayScreen(),
          ),
        );
        break;
      case 'mascota':
        await Navigator.push(
          context,
          MaterialPageRoute(
            settings: RouteSettings(arguments: args),
            builder: (context) => const MascotaScreen(),
          ),
        );
        break;
      case 'estadisticas':
        await Navigator.pushNamed(context, '/estadisticas', arguments: args);
        break;
      case 'ajustes':
        await Navigator.pushNamed(context, '/ajustes', arguments: args);
        break;
    }

    if (!mounted) return;

    await recargarTodo();
  }

  // ============================================================
  // FILTROS
  // ============================================================

  bool coincideBusqueda(Map<String, dynamic> mision) {
    final texto = busqueda.trim().toLowerCase();
    if (texto.isEmpty) return true;

    final campos = [
      mision['titulo'],
      mision['nombre'],
      mision['descripcion'],
      mision['categoria'],
      mision['tipo'],
    ];

    return campos.any((c) => (c ?? '').toString().toLowerCase().contains(texto));
  }

  bool coincideFiltroTiempo(Map<String, dynamic> mision) {
    if (filtroTiempo == 'todas' || mision['esDiaria'] == true) return true;

    final inicio = convertirFecha(mision['fecha_inicio']);
    final fin = convertirFecha(mision['fecha_fin']);
    final hoy = DateTime(ahoraTick.year, ahoraTick.month, ahoraTick.day);

    if (filtroTiempo == 'hoy') {
      return esMismaFecha(inicio, hoy) || esMismaFecha(fin, hoy);
    }

    // Esta semana: de lunes a domingo
    final lunes = hoy.subtract(Duration(days: hoy.weekday - 1));
    final siguienteLunes = lunes.add(const Duration(days: 7));

    bool dentro(DateTime? f) {
      return f != null && !f.isBefore(lunes) && f.isBefore(siguienteLunes);
    }

    return dentro(inicio) || dentro(fin);
  }

  List<Map<String, dynamic>> get misionesDiariasDashboard {
    final lista = misionesDiariasHoy
        .map(mapearMisionDiariaHoyAMisionDashboard)
        .toList();

    lista.sort((a, b) {
      final ca = a['completada'] == true ? 1 : 0;
      final cb = b['completada'] == true ? 1 : 0;
      if (ca != cb) return ca.compareTo(cb);
      return (a['horaInicio'] ?? '').toString().compareTo((b['horaInicio'] ?? '').toString());
    });

    return lista;
  }

  List<Map<String, dynamic>> get misionesFiltradas {
    if (filtroMisiones == 'prioridades') {
      return misionesPorPrioridad;
    }

    if (filtroMisiones == 'vida_diaria') {
      return misionesDiariasDashboard.where(coincideBusqueda).toList();
    }

    var lista = obtenerMisionesPorEstado(filtroMisiones)
        .where(coincideFiltroTipoMision)
        .where(coincideBusqueda)
        .where(coincideFiltroTiempo)
        .toList();

    lista = filtroMisiones == 'terminadas'
        ? ordenarTerminadasPorProximidadAFin(lista)
        : ordenarMisiones(lista);

    return lista;
  }

  int contarEstado(String filtro) {
    return obtenerMisionesPorEstado(filtro).length;
  }

  int get diariasCompletadasHoy {
    return misionesDiariasHoy
        .where((m) => boolDesdeValor(m['completada_hoy'], false))
        .length;
  }

  String get tituloFiltro {
    switch (filtroMisiones) {
      case 'prioridades':
        return 'Prioridades';
      case 'vida_diaria':
        return 'Vida diaria de hoy';
      case 'proximas':
        return 'Misiones próximas';
      case 'vencidas':
        return 'Misiones vencidas';
      case 'terminadas':
        return 'Terminadas hoy';
      default:
        return 'Misiones pendientes';
    }
  }

  String get textoVacioFiltro {
    switch (filtroMisiones) {
      case 'prioridades':
        return 'Aún no tienes prioridades. Abre el menú ⋯ de una misión pendiente y elige "Agregar a prioridades".';
      case 'vida_diaria':
        return 'No tienes vida diaria para hoy. Agrégala desde la sección Vida diaria.';
      case 'proximas':
        return 'No tienes misiones próximas.';
      case 'vencidas':
        return 'No tienes misiones vencidas recientes. ¡Bien!';
      case 'terminadas':
        return 'Hoy todavía no terminas misiones. Las que completes hoy aparecerán aquí hasta mañana.';
      default:
        return 'No tienes misiones pendientes.';
    }
  }

  // ============================================================
  // DATOS DE NIVEL
  // ============================================================

  double limitar01(double valor) {
    if (valor.isNaN || valor < 0) return 0;
    if (valor > 1) return 1;
    return valor;
  }

  double get progresoNivel {
    final porcentaje = doubleDesdeMapa(nivelInfo, ['porcentaje', 'progreso']);

    // El servidor manda el porcentaje de 0 a 100.
    if (porcentaje != null) return limitar01(porcentaje / 100);

    final inicio = intDesdeMapa(nivelInfo, ['exp_nivel_actual']) ?? 0;
    final siguiente = intDesdeMapa(nivelInfo, ['exp_siguiente_nivel']);

    if (siguiente == null || siguiente <= inicio) return 0;

    return limitar01((xpTotal - inicio) / (siguiente - inicio));
  }

  String get textoNivelProgreso {
    if (nivelInfo == null) return 'Consultando tu nivel...';

    final faltan = intDesdeMapa(nivelInfo, ['exp_para_subir']) ?? 0;
    final siguiente = intDesdeMapa(nivelInfo, ['siguiente_nivel']) ?? (nivelActual + 1);

    if (faltan > 0) return 'Faltan $faltan XP para nivel $siguiente';

    if (nivelInfo?['siguiente_nivel'] == null) return '¡Nivel máximo alcanzado!';

    return 'Listo para nivel $siguiente';
  }

  String get rangoActual {
    final rango = nivelInfo?['rango']?.toString();
    if (rango != null && rango.isNotEmpty) return rango;
    return Noche.rangoPorNivel(nivelActual);
  }

  Map<String, dynamic> get datosMascota {
    final raw = mascotaInfo?['mascota'];
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  String get textoHoraServidor {
    final hora = formatearHora(obtenerAhoraActual()) ?? '--:--';
    return usandoHoraServidor ? 'Servidor $hora' : 'Dispositivo $hora';
  }

  // ============================================================
  // INTERFAZ
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Noche.fondo,
      body: Stack(
        children: [
          const Positioned.fill(child: NocheFondo()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final escritorio = constraints.maxWidth >= anchoEscritorio;

                if (escritorio) {
                  return Row(
                    children: [
                      buildSidebar(),
                      Expanded(
                        child: buildContenido(
                          escritorio: true,
                          ancho: constraints.maxWidth - 262,
                        ),
                      ),
                    ],
                  );
                }

                return Column(
                  children: [
                    Expanded(
                      child: buildContenido(
                        escritorio: false,
                        ancho: constraints.maxWidth,
                      ),
                    ),
                    buildBottomNav(),
                  ],
                );
              },
            ),
          ),
          if (mostrarLevelUp) buildLevelUpOverlay(size),
          if (mostrarConfirmLogout) buildLogoutOverlay(size),
        ],
      ),
    );
  }

  // ---------- Navegación ----------

  static const List<Map<String, dynamic>> seccionesNav = [
    {'id': 'inicio', 'label': 'Inicio', 'icon': Icons.home_rounded},
    {'id': 'misiones', 'label': 'Misiones', 'icon': Icons.flag_outlined},
    {'id': 'vida_diaria', 'label': 'Vida diaria', 'icon': Icons.event_available_outlined},
    {'id': 'mascota', 'label': 'Mascota', 'icon': Icons.pets},
    {'id': 'estadisticas', 'label': 'Estadísticas', 'icon': Icons.bar_chart_rounded},
    {'id': 'ajustes', 'label': 'Ajustes', 'icon': Icons.settings_outlined},
  ];

  Widget buildSidebar() {
    final nombre = (usuario?['nombre_usuario'] ?? 'Jugador').toString();
    final mascota = datosMascota;

    return Container(
      width: 250,
      margin: const EdgeInsets.fromLTRB(12, 12, 0, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF2A2172).withOpacity(0.92),
            const Color(0xFF15103D).withOpacity(0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Noche.borde.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
            child: Row(
              children: [
                logoHuella(44),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...seccionesNav.map((s) {
            final activo = s['id'] == 'inicio';

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => navegar(s['id'] as String),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: activo
                          ? const LinearGradient(
                              colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                            )
                          : null,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: activo
                          ? [
                              BoxShadow(
                                color: Noche.morado.withOpacity(0.45),
                                blurRadius: 14,
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          s['icon'] as IconData,
                          color: activo ? Colors.white : Noche.textoSuave,
                          size: 24,
                        ),
                        const SizedBox(width: 14),
                        Text(
                          s['label'] as String,
                          style: TextStyle(
                            color: activo ? Colors.white : Noche.textoSuave,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          GestureDetector(
            onTap: () => navegar('mascota'),
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.bottomCenter,
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 190,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B3470),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: MascotaAnimada(
                        key: mascotaKey,
                        alto: 165,
                        mostrarSombra: false,
                        dormida: mascota['estado'] == 'dormida',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  mascota['nombre']?.toString() ?? 'Tu mascota',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Nv ${mascota['nivel'] ?? 0} · +${mascota['bono_porcentaje'] ?? 0}% XP',
                  style: const TextStyle(
                    color: Noche.lila,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: TextButton.icon(
              onPressed: iniciarAnimacionConfirmLogout,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFFDA4AF),
              ),
              icon: const Icon(Icons.logout, size: 18),
              label: const Text(
                'Cerrar sesión',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBottomNav() {
    const visibles = ['inicio', 'misiones', 'vida_diaria', 'mascota', 'estadisticas'];
    final items = seccionesNav.where((s) => visibles.contains(s['id'])).toList();

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: Noche.panelDecoracion(radio: 26),
      child: Row(
        children: items.map((s) {
          final activo = s['id'] == 'inicio';

          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => navegar(s['id'] as String),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  gradient: activo
                      ? const LinearGradient(
                          colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      s['icon'] as IconData,
                      color: activo ? Colors.white : Noche.textoSuave,
                      size: 24,
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        s['label'] as String,
                        maxLines: 1,
                        style: TextStyle(
                          color: activo ? Colors.white : Noche.textoSuave,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget logoHuella(double tamano) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFFA78BFA), Color(0xFF6D28D9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white.withOpacity(0.7), width: 2),
        boxShadow: [
          BoxShadow(color: Noche.morado.withOpacity(0.55), blurRadius: 12),
        ],
      ),
      child: Icon(Icons.pets, color: Colors.white, size: tamano * 0.52),
    );
  }

  // ---------- Contenido principal ----------

  Widget buildContenido({required bool escritorio, required double ancho}) {
    final padding = escritorio ? 20.0 : 14.0;
    final anchoUtil = ancho - padding * 2;

    return RefreshIndicator(
      color: Noche.morado,
      onRefresh: recargarTodo,
      child: ListView(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(padding, 12, padding, 28),
        children: [
          buildBarraSuperior(escritorio),
          const SizedBox(height: 12),
          buildHero(escritorio),
          const SizedBox(height: 14),
          buildTarjetasFiltro(escritorio, anchoUtil),
          const SizedBox(height: 16),
          if (escritorio)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: buildPanelMisiones(compacto: false)),
                const SizedBox(width: 16),
                SizedBox(
                  width: 310,
                  child: Column(
                    children: [
                      buildTarjetaProgreso(),
                      const SizedBox(height: 14),
                      buildTarjetaRacha(),
                      const SizedBox(height: 14),
                      buildTarjetaExperiencia(),
                      const SizedBox(height: 14),
                      buildTarjetaMetas(),
                    ],
                  ),
                ),
              ],
            )
          else ...[
            if (anchoUtil >= 360)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 3, child: buildTarjetaProgreso(compacta: true)),
                    const SizedBox(width: 12),
                    Expanded(flex: 2, child: buildTarjetaRacha(compacta: true)),
                  ],
                ),
              )
            else ...[
              buildTarjetaProgreso(compacta: true),
              const SizedBox(height: 12),
              buildTarjetaRacha(compacta: true),
            ],
            const SizedBox(height: 16),
            buildPanelMisiones(compacto: anchoUtil < 560),
            const SizedBox(height: 16),
            if (anchoUtil >= 360)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: buildTarjetaExperiencia()),
                    const SizedBox(width: 12),
                    Expanded(child: buildTarjetaMetas()),
                  ],
                ),
              )
            else ...[
              buildTarjetaExperiencia(),
              const SizedBox(height: 12),
              buildTarjetaMetas(),
            ],
          ],
        ],
      ),
    );
  }

  Widget botonCircular({
    required IconData icono,
    required VoidCallback? onTap,
    String? tooltip,
    bool punto = false,
    Widget? hijo,
  }) {
    final boton = GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2A2270).withOpacity(0.9),
                border: Border.all(color: Noche.borde.withOpacity(0.6)),
              ),
              child: Center(
                child: hijo ?? Icon(icono, color: Colors.white, size: 22),
              ),
            ),
            if (punto)
              Positioned(
                right: 2,
                top: 2,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: Noche.rojo,
                    shape: BoxShape.circle,
                    border: Border.all(color: Noche.fondo, width: 2),
                  ),
                ),
              ),
          ],
        ),
      );

    if (tooltip == null) return boton;

    return Tooltip(message: tooltip, child: boton);
  }

  Widget buildBarraSuperior(bool escritorio) {
    final nombre = (usuario?['nombre_usuario'] ?? 'Jugador').toString();
    final vencidas = contarEstado('vencidas');

    return Row(
      children: [
        if (!escritorio) ...[
          logoHuella(40),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ] else
          Expanded(
            child: Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 14,
                  color: usandoHoraServidor ? Noche.verde : Noche.textoTenue,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    '$textoHoraServidor${zonaHorariaServidor == null ? '' : ' • $zonaHorariaServidor'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: usandoHoraServidor ? Noche.verde : Noche.textoTenue,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        botonCircular(
          icono: Icons.refresh,
          tooltip: 'Recargar',
          onTap: recargando ? null : recargarTodo,
          hijo: recargando
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                )
              : null,
        ),
        const SizedBox(width: 8),
        botonCircular(
          icono: Icons.notifications_none_rounded,
          tooltip: vencidas > 0 ? '$vencidas vencidas' : 'Sin avisos',
          punto: vencidas > 0,
          onTap: () => seleccionarFiltro('vencidas'),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<String>(
          tooltip: 'Cuenta',
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onSelected: (valor) {
            if (valor == 'salir') {
              iniciarAnimacionConfirmLogout();
            } else {
              navegar(valor);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'ajustes',
              child: ListTile(
                dense: true,
                leading: Icon(Icons.settings_outlined),
                title: Text('Ajustes'),
              ),
            ),
            PopupMenuItem(
              value: 'estadisticas',
              child: ListTile(
                dense: true,
                leading: Icon(Icons.bar_chart_rounded),
                title: Text('Estadísticas'),
              ),
            ),
            PopupMenuItem(
              value: 'salir',
              child: ListTile(
                dense: true,
                leading: Icon(Icons.logout, color: Color(0xFFE11D48)),
                title: Text('Cerrar sesión'),
              ),
            ),
          ],
          child: botonCircular(icono: Icons.person_outline_rounded, onTap: null),
        ),
      ],
    );
  }

  Widget buildHero(bool escritorio) {
    final nombre = (usuario?['nombre_usuario'] ?? 'Jugador').toString();
    final mascota = datosMascota;
    final bono = toInt(mascota['bono_porcentaje'], 0);

    final datos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white,
            fontSize: escritorio ? 30 : 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded, color: Color(0xFFFACC15), size: 26),
                const SizedBox(width: 4),
                Text(
                  'Nivel $nivelActual',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: escritorio ? 22 : 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            pildora(
              icono: Icons.emoji_events,
              texto: 'Rango $rangoActual',
              color: const Color(0xFFFACC15),
            ),
            if (bono > 0)
              pildora(
                icono: Icons.pets,
                texto: '+$bono% XP',
                color: Noche.verde,
              ),
          ],
        ),
      ],
    );

    final tarjetaXp = Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1550).withOpacity(0.75),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Noche.borde.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$xpTotal XP total',
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          BarraGradiente(valor: progresoNivel, alto: 14),
          const SizedBox(height: 7),
          Text(
            textoNivelProgreso,
            style: const TextStyle(
              color: Noche.textoSuave,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );

    if (escritorio) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: Noche.panelDecoracion(radio: 26),
        child: Row(
          children: [
            Container(
              width: 104,
              height: 104,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const SweepGradient(
                  colors: [Color(0xFFD946EF), Color(0xFF8B5CF6), Color(0xFF22D3EE), Color(0xFFD946EF)],
                ),
                boxShadow: [
                  BoxShadow(color: Noche.morado.withOpacity(0.6), blurRadius: 22),
                ],
              ),
              child: logoHuella(94),
            ),
            const SizedBox(width: 18),
            Expanded(flex: 4, child: datos),
            const SizedBox(width: 18),
            Expanded(flex: 5, child: tarjetaXp),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 8, 12, 12),
      decoration: Noche.panelDecoracion(radio: 26),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          MascotaAnimada(
            key: mascotaKey,
            alto: 118,
            dormida: mascota['estado'] == 'dormida',
            onTap: () {},
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                datos,
                const SizedBox(height: 10),
                tarjetaXp,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget pildora({
    required IconData icono,
    required String texto,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1550).withOpacity(0.8),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            texto,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Tarjetas de filtro ----------

  void seleccionarFiltro(String id) {
    setState(() {
      filtroMisiones = id;
    });
  }

  Widget buildTarjetasFiltro(bool escritorio, double anchoUtil) {
    final tarjetas = [
      {
        'id': 'prioridades',
        'label': 'Prioridades',
        'icon': Icons.flag_rounded,
        'color': const Color(0xFF8B5CF6),
        'badge': '${misionesPorPrioridad.length}',
      },
      {
        'id': 'vida_diaria',
        'label': 'Vida diaria',
        'icon': Icons.event_available_rounded,
        'color': const Color(0xFF0EA5E9),
        'badge': '$diariasCompletadasHoy/${misionesDiariasHoy.length}',
      },
      {
        'id': 'pendientes',
        'label': 'Pendientes',
        'icon': Icons.assignment_outlined,
        'color': const Color(0xFFF59E0B),
        'badge': '${contarEstado('pendientes')}',
      },
      {
        'id': 'proximas',
        'label': 'Próximas',
        'icon': Icons.schedule_rounded,
        'color': const Color(0xFF6366F1),
        'badge': '${contarEstado('proximas')}',
      },
      {
        'id': 'vencidas',
        'label': 'Vencidas',
        'icon': Icons.warning_amber_rounded,
        'color': const Color(0xFFE11D48),
        'badge': '${contarEstado('vencidas')}',
      },
      {
        'id': 'terminadas',
        'label': 'Terminadas',
        'icon': Icons.check_circle_rounded,
        'color': const Color(0xFF10B981),
        'badge': '${contarEstado('terminadas')}',
      },
    ];

    final columnas = escritorio ? 6 : (anchoUtil >= 520 ? 6 : 3);
    const espacio = 10.0;
    final anchoTarjeta = ((anchoUtil - espacio * (columnas - 1)) / columnas).floorToDouble();

    return Wrap(
      spacing: espacio,
      runSpacing: espacio,
      children: tarjetas.map((t) {
        return SizedBox(
          width: anchoTarjeta,
          child: TarjetaFiltro(
            label: t['label'] as String,
            icono: t['icon'] as IconData,
            color: t['color'] as Color,
            badge: t['badge'] as String,
            activa: filtroMisiones == t['id'],
            onTap: () => seleccionarFiltro(t['id'] as String),
          ),
        );
      }).toList(),
    );
  }

  // ---------- Panel de misiones ----------

  Widget buildPanelMisiones({required bool compacto}) {
    final lista = misionesFiltradas;
    final esPrioridades = filtroMisiones == 'prioridades';
    final esDiaria = filtroMisiones == 'vida_diaria';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      decoration: Noche.panelDecoracion(radio: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                esDiaria ? Icons.event_available_rounded : Icons.flag_rounded,
                color: Noche.rosa,
                size: 28,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tituloFiltro,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (esDiaria)
                TextButton.icon(
                  onPressed: () => navegar('vida_diaria'),
                  style: TextButton.styleFrom(foregroundColor: Noche.lila),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Agregar', style: TextStyle(fontWeight: FontWeight.w800)),
                )
              else
                TextButton.icon(
                  onPressed: () => navegar('misiones'),
                  style: TextButton.styleFrom(foregroundColor: Noche.lila),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Nueva', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (esPrioridades)
            buildAyudaPrioridades()
          else
            buildControlesFiltro(compacto: compacto, esDiaria: esDiaria),
          const SizedBox(height: 12),
          if (!cargaInicialHecha && lista.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            )
          else if (lista.isEmpty)
            buildVacio()
          else if (esPrioridades)
            buildListaPrioridades(lista, compacto)
          else
            ...lista.map((mision) => buildTarjetaMision(mision, compacto)),
        ],
      ),
    );
  }

  Widget buildAyudaPrioridades() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Icon(Icons.drag_indicator_rounded, color: Noche.lila),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Arrastra cada misión desde el ícono ⠿ para cambiar el orden. #1 es lo primero que harás.',
              style: TextStyle(
                color: Noche.textoSuave,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget chipTiempo(String id, String label, IconData? icono) {
    final activo = filtroTiempo == id;

    return GestureDetector(
      onTap: () => setState(() => filtroTiempo = id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          gradient: activo
              ? const LinearGradient(colors: [Color(0xFFC4B5FD), Color(0xFFA78BFA)])
              : null,
          color: activo ? null : const Color(0xFF1B1550).withOpacity(0.7),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: activo ? Colors.transparent : Noche.borde.withOpacity(0.6),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icono != null) ...[
              Icon(icono, size: 16, color: activo ? Noche.tarjetaTexto : Colors.white),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: activo ? Noche.tarjetaTexto : Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildControlesFiltro({required bool compacto, required bool esDiaria}) {
    final buscador = SizedBox(
      height: 44,
      child: TextField(
        controller: busquedaController,
        onChanged: (valor) => setState(() => busqueda = valor),
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        cursorColor: Noche.lila,
        decoration: InputDecoration(
          hintText: 'Buscar misión...',
          hintStyle: const TextStyle(color: Noche.textoTenue),
          prefixIcon: const Icon(Icons.search, color: Noche.textoSuave),
          suffixIcon: busqueda.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, color: Noche.textoSuave, size: 18),
                  onPressed: () {
                    busquedaController.clear();
                    setState(() => busqueda = '');
                  },
                ),
          filled: true,
          fillColor: const Color(0xFF1B1550).withOpacity(0.7),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide(color: Noche.borde.withOpacity(0.6)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide(color: Noche.borde.withOpacity(0.6)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: const BorderSide(color: Noche.lila),
          ),
        ),
      ),
    );

    if (esDiaria) return buscador;

    final categoriaActiva = filtroTipoMision != filtroTodosTipos &&
        tiposMisionesDisponibles.contains(filtroTipoMision);

    final chips = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        chipTiempo('todas', 'Todas', null),
        chipTiempo('hoy', 'Hoy', Icons.calendar_today_rounded),
        chipTiempo('semana', 'Esta semana', Icons.date_range_rounded),
        GestureDetector(
          onTap: seleccionarTipoMisionConBuscador,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: categoriaActiva
                  ? Noche.morado.withOpacity(0.35)
                  : const Color(0xFF1B1550).withOpacity(0.7),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Noche.borde.withOpacity(0.6)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.tune_rounded, size: 16, color: Colors.white),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    categoriaActiva ? filtroTipoMision : 'Categoría',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (compacto) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [chips, const SizedBox(height: 10), buscador],
      );
    }

    return Row(
      children: [
        Expanded(child: chips),
        const SizedBox(width: 10),
        SizedBox(width: 240, child: buscador),
      ],
    );
  }

  Future<void> seleccionarTipoMisionConBuscador() async {
    final tipos = tiposMisionesDisponibles;

    final seleccionado = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        String texto = '';

        return StatefulBuilder(
          builder: (context, setLocalState) {
            final filtrados = tipos
                .where((t) => t.toLowerCase().contains(texto.trim().toLowerCase()))
                .toList();

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              title: const Text(
                'Filtrar por categoría',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              content: SizedBox(
                width: 400,
                height: 400,
                child: Column(
                  children: [
                    TextField(
                      autofocus: true,
                      onChanged: (v) => setLocalState(() => texto = v),
                      decoration: InputDecoration(
                        hintText: 'Buscar categoría...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.all_inclusive, color: Noche.moradoFuerte),
                            title: const Text('Todas', style: TextStyle(fontWeight: FontWeight.w900)),
                            trailing: filtroTipoMision == filtroTodosTipos
                                ? const Icon(Icons.check_circle, color: Color(0xFF10B981))
                                : null,
                            onTap: () => Navigator.pop(dialogContext, filtroTodosTipos),
                          ),
                          ...filtrados.map((tipo) {
                            return ListTile(
                              leading: Icon(obtenerIconoPorTipo(tipo), color: obtenerColorPorTipo(tipo)),
                              title: Text(tipo, style: const TextStyle(fontWeight: FontWeight.w800)),
                              trailing: filtroTipoMision == tipo
                                  ? const Icon(Icons.check_circle, color: Color(0xFF10B981))
                                  : null,
                              onTap: () => Navigator.pop(dialogContext, tipo),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (seleccionado == null || !mounted) return;

    setState(() {
      filtroTipoMision = seleccionado;
    });
  }

  Widget buildVacio() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.10)),
      ),
      child: Column(
        children: [
          const Icon(Icons.nights_stay_rounded, color: Noche.lila, size: 40),
          const SizedBox(height: 10),
          Text(
            textoVacioFiltro,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Noche.textoSuave,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTarjetaMision(
    Map<String, dynamic> mision,
    bool compacto, {
    Widget? manija,
    Key? key,
  }) {
    final id = toInt(mision['id'], 0);
    final accionando = mision['esDiaria'] == true
        ? idMisionDiariaAccionando == id
        : idMisionAccionando == id;

    return TarjetaMision(
      key: key,
      mision: mision,
      compacto: compacto,
      accionando: accionando,
      puedeCompletar: puedeCompletar(mision),
      manija: manija,
      onTap: () => abrirDetalle(mision),
      onCompletar: () => completarMision(mision),
      onCambiarFecha: () => cambiarFechaTerminado(mision),
      onMenu: (accion) {
        switch (accion) {
          case 'detalle':
            abrirDetalle(mision);
            break;
          case 'prioridad':
            abrirModalOrdenPrioridad(mision);
            break;
          case 'quitar_prioridad':
            guardarOrdenPrioridad(mision, null);
            break;
          case 'fecha':
            cambiarFechaTerminado(mision);
            break;
          case 'completar':
            completarMision(mision);
            break;
        }
      },
    );
  }

  Widget buildListaPrioridades(List<Map<String, dynamic>> lista, bool compacto) {
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: lista.length,
      onReorder: reordenarPrioridades,
      proxyDecorator: (child, index, animation) {
        return Material(
          color: Colors.transparent,
          elevation: 10,
          shadowColor: Noche.morado.withOpacity(0.6),
          borderRadius: BorderRadius.circular(22),
          child: child,
        );
      },
      itemBuilder: (context, index) {
        final mision = lista[index];

        return buildTarjetaMision(
          mision,
          compacto,
          key: ValueKey('prioridad_${mision['id']}'),
          manija: ReorderableDragStartListener(
            index: index,
            child: const MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  Icons.drag_indicator_rounded,
                  color: Color(0xFF8B87B8),
                  size: 26,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------- Tarjetas laterales ----------

  Map<String, dynamic> get progresoResumen {
    final raw = resumen?['progreso'];
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  Widget encabezadoTarjeta(IconData icono, Color color, String titulo) {
    return Row(
      children: [
        Icon(icono, color: color, size: 24),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }

  Widget filaLeyenda(IconData icono, Color color, String texto, int valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icono, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Noche.textoSuave,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            '$valor',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTarjetaProgreso({bool compacta = false}) {
    final p = progresoResumen;
    final porcentaje = toInt(p['porcentaje'], 0);
    final anillo = compacta ? 92.0 : 110.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: Noche.panelDecoracion(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          encabezadoTarjeta(Icons.insights_rounded, Noche.cian, 'Progreso general'),
          const SizedBox(height: 10),
          Row(
            children: [
              AnilloProgreso(valor: porcentaje / 100, tamano: anillo),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    filaLeyenda(Icons.flag_rounded, Noche.lila, 'Total', toInt(p['total'], 0)),
                    filaLeyenda(Icons.check_circle, Noche.verde, 'Terminadas', toInt(p['terminadas'], 0)),
                    filaLeyenda(Icons.schedule_rounded, Noche.cian, 'En proceso', toInt(p['en_proceso'], 0)),
                    filaLeyenda(Icons.warning_amber_rounded, Noche.rojo, 'Vencidas', toInt(p['vencidas'], 0)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildTarjetaRacha({bool compacta = false}) {
    final dias = toInt(resumen?['racha_dias'], 0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: Noche.panelDecoracion(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          encabezadoTarjeta(Icons.local_fire_department_rounded, Noche.naranja, 'Racha'),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!compacta)
                      const Text(
                        'Racha actual',
                        style: TextStyle(
                          color: Noche.textoSuave,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        dias == 1 ? '1 día' : '$dias días',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF818CF8), Color(0xFF6D28D9)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.event_available_rounded, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            dias == 0 ? 'Completa algo hoy para iniciarla' : '¡No la rompas!',
            style: const TextStyle(
              color: Noche.textoTenue,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTarjetaExperiencia() {
    final semana = resumen?['exp_por_dia'];
    final valores = semana is List
        ? semana.map((d) => d is Map ? toInt(d['exp'], 0) : 0).toList()
        : <int>[];
    final total = toInt(resumen?['exp_semana'], 0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: Noche.panelDecoracion(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          encabezadoTarjeta(Icons.bolt_rounded, const Color(0xFFFACC15), 'Experiencia'),
          const SizedBox(height: 8),
          const Text(
            'Últimos 7 días',
            style: TextStyle(
              color: Noche.textoSuave,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '+$total XP',
                    style: const TextStyle(
                      color: Noche.verde,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              BarrasSemana(valores: valores),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildTarjetaMetas() {
    final metas = resumen?['metas_dia'];
    final m = metas is Map ? Map<String, dynamic>.from(metas) : <String, dynamic>{};
    final total = toInt(m['total'], 0);
    final hechas = toInt(m['completadas'], 0);
    final porcentaje = toInt(m['porcentaje'], 0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: Noche.panelDecoracion(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          encabezadoTarjeta(Icons.track_changes_rounded, Noche.cian, 'Metas del día'),
          const SizedBox(height: 10),
          Text(
            total == 0 ? 'Sin metas para hoy' : '$hechas de $total completadas',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : hechas / total,
                    minHeight: 12,
                    backgroundColor: Colors.white.withOpacity(0.12),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF34D399)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$porcentaje%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Vida diaria de hoy + misiones que vencen hoy',
            style: TextStyle(
              color: Noche.textoTenue,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildLevelUpOverlay(Size size) {
    return AnimatedBuilder(
      animation: levelUpController,
      builder: (context, child) {
        return Positioned.fill(
          child: Opacity(
            opacity: levelOpacityAnimation.value,
            child: Container(
              color: const Color(0xFF0F172A).withOpacity(0.78),
              alignment: Alignment.center,
              child: Transform.scale(
                scale: levelScaleAnimation.value,
                child: Container(
                  width: size.width * 0.82,
                  constraints: const BoxConstraints(maxWidth: 360),
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: const Color(0xFFFACC15),
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFACC15).withOpacity(0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: tema.barraXp,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFFEF3C7),
                            width: 5,
                          ),
                        ),
                        child: const Icon(
                          Icons.emoji_events,
                          color: Colors.white,
                          size: 52,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '¡Subiste de nivel!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: tema.texto,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Ahora eres nivel $nivelActual',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: tema.textoSuave,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.star,
                            color: Color(0xFFFACC15),
                            size: 20,
                          ),
                          SizedBox(width: 14),
                          Icon(
                            Icons.auto_awesome,
                            color: Color(0xFFFACC15),
                            size: 24,
                          ),
                          SizedBox(width: 14),
                          Icon(
                            Icons.star,
                            color: Color(0xFFFACC15),
                            size: 20,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildLogoutOverlay(Size size) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        logoutController,
        logoutSpinController,
      ]),
      builder: (context, child) {
        return Positioned.fill(
          child: Opacity(
            opacity: logoutOpacityAnimation.value,
            child: Container(
              color: const Color(0xFF0F172A).withOpacity(0.82),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              alignment: Alignment.center,
              child: Transform.translate(
                offset: Offset(0, logoutTranslateAnimation.value),
                child: Transform.scale(
                  scale: logoutScaleAnimation.value,
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxWidth: 370),
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: const Color(0xFFFECACA),
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFEF4444).withOpacity(0.28),
                          blurRadius: 26,
                          offset: const Offset(0, 15),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.rotate(
                          angle: cerrandoSesion
                              ? logoutSpinController.value * 6.28318530718
                              : 0,
                          child: Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFFEE2E2),
                                width: 6,
                              ),
                            ),
                            child: Icon(
                              cerrandoSesion ? Icons.sync : Icons.logout,
                              color: Colors.white,
                              size: 44,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          cerrandoSesion
                              ? 'Cerrando sesión...'
                              : '¿Cerrar sesión?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: tema.texto,
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          cerrandoSesion
                              ? 'Guardando salida y limpiando tu sesión.'
                              : 'Tu avance queda guardado. Para volver tendrás que iniciar sesión de nuevo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: tema.textoSuave,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (cerrandoSesion)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              CircularProgressIndicator(
                                color: Color(0xFFEF4444),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Saliendo del tablero',
                                style: TextStyle(
                                  color: Color(0xFFB91C1C),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: cancelarCerrarSesion,
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  child: const Text(
                                    'Cancelar',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: cerrarSesion,
                                  icon: const Icon(Icons.logout, size: 18),
                                  label: const Text(
                                    'Salir',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFEF4444),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// WIDGETS DEL TABLERO
// ============================================================

class TarjetaFiltro extends StatelessWidget {
  final String label;
  final IconData icono;
  final Color color;
  final String badge;
  final bool activa;
  final VoidCallback onTap;

  const TarjetaFiltro({
    super.key,
    required this.label,
    required this.icono,
    required this.color,
    required this.badge,
    required this.activa,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 96,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withOpacity(activa ? 0.62 : 0.30),
              color.withOpacity(activa ? 0.28 : 0.10),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: color.withOpacity(activa ? 1 : 0.55),
            width: activa ? 2.2 : 1.3,
          ),
          boxShadow: activa
              ? [BoxShadow(color: color.withOpacity(0.55), blurRadius: 18)]
              : const [],
        ),
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icono, color: Colors.white, size: 32),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                constraints: const BoxConstraints(minWidth: 24),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withOpacity(0.85), width: 1.4),
                ),
                child: Text(
                  badge,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EstiloMision {
  final Color fondo;
  final Color franja;
  final Color pildoraFondo;
  final Color pildoraTexto;

  const _EstiloMision(this.fondo, this.franja, this.pildoraFondo, this.pildoraTexto);
}

class TarjetaMision extends StatelessWidget {
  final Map<String, dynamic> mision;
  final bool compacto;
  final bool accionando;
  final bool puedeCompletar;
  final Widget? manija;
  final VoidCallback onTap;
  final VoidCallback onCompletar;
  final VoidCallback onCambiarFecha;
  final ValueChanged<String> onMenu;

  const TarjetaMision({
    super.key,
    required this.mision,
    required this.compacto,
    required this.accionando,
    required this.puedeCompletar,
    required this.onTap,
    required this.onCompletar,
    required this.onCambiarFecha,
    required this.onMenu,
    this.manija,
  });

  static String _estatus(dynamic v) => (v ?? '').toString().trim().toLowerCase();

  static bool _terminado(dynamic v) {
    final e = _estatus(v);
    return e == 'completada' || e == 'completado' || e == 'terminada' || e == 'terminado';
  }

  static bool _noCumplido(dynamic v) {
    final e = _estatus(v);
    return e == 'no_cumplida' || e == 'no cumplida' || e == 'fallida' || e == 'vencida';
  }

  static int _entero(dynamic v) {
    if (v is int) return v;
    if (v is double) return v.round();
    return int.tryParse('${v ?? ''}') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final esDiaria = mision['esDiaria'] == true;
    final completada = mision['completada'] == true || _terminado(mision['estatus']);
    final noCumplida = !esDiaria && (mision['noCumplida'] == true || _noCumplido(mision['estatus']));
    final estado = mision['estadoTiempo']?.toString() ?? '';
    final vencida = !esDiaria && estado == 'vencida';
    final porAbrir = !esDiaria && estado == 'por_abrir';
    final futura = !esDiaria && estado == 'futura';
    final atrasada = !esDiaria && estado == 'atrasada';
    final enProceso = !esDiaria && estado == 'en_proceso';
    final orden = int.tryParse('${mision['orden_prioridad'] ?? ''}');
    final xp = _entero(mision['xp'] ?? mision['valor_exp']);
    final subsTotal = _entero(mision['submisiones_total']);
    final subsHechas = _entero(mision['submisiones_completadas']);
    final subsPendientes = subsTotal - subsHechas;

    final prioridad = (mision['prioridad'] ?? 'media').toString().toLowerCase();
    final prioridadTexto = prioridad == 'alta' || prioridad == 'high'
        ? 'Alta'
        : prioridad == 'baja' || prioridad == 'low'
            ? 'Baja'
            : 'Media';
    final prioridadColor = prioridad == 'alta' || prioridad == 'high'
        ? const Color(0xFFE11D48)
        : prioridad == 'baja' || prioridad == 'low'
            ? const Color(0xFF16A34A)
            : const Color(0xFFD97706);

    String textoEstado() {
      if (esDiaria) return completada ? 'Cumplida hoy' : 'Hoy';
      if (completada) return 'Terminada';
      if (noCumplida) return 'No cumplida';
      if (vencida) return 'Vencida';
      if (atrasada) return 'Atrasada';
      if (enProceso) return 'En proceso';
      if (porAbrir) return 'Abre pronto';
      if (futura) return 'Próxima';
      return 'Activa';
    }

    _EstiloMision estilo;
    if (noCumplida || vencida) {
      estilo = const _EstiloMision(Color(0xFFFCEFF5), Color(0xFFE11D48), Color(0xFFFFE4E6), Color(0xFFBE123C));
    } else if (completada) {
      estilo = const _EstiloMision(Color(0xFFF0FDF4), Color(0xFF16A34A), Color(0xFFDCFCE7), Color(0xFF15803D));
    } else if (esDiaria) {
      estilo = const _EstiloMision(Color(0xFFEFF8FF), Color(0xFF0EA5E9), Color(0xFFE0F2FE), Color(0xFF0369A1));
    } else if (atrasada) {
      estilo = const _EstiloMision(Color(0xFFFFFAEB), Color(0xFFF59E0B), Color(0xFFFEF3C7), Color(0xFF92400E));
    } else if (enProceso) {
      estilo = const _EstiloMision(Color(0xFFF0FDF7), Color(0xFF10B981), Color(0xFFD1FAE5), Color(0xFF047857));
    } else if (porAbrir || futura) {
      estilo = const _EstiloMision(Color(0xFFEFF4FF), Color(0xFF3B82F6), Color(0xFFDBEAFE), Color(0xFF1D4ED8));
    } else {
      estilo = const _EstiloMision(Color(0xFFF6F3FF), Color(0xFF8B5CF6), Color(0xFFEDE9FE), Color(0xFF6D28D9));
    }

    final Color colorIcono = (noCumplida || vencida)
        ? const Color(0xFFE11D48)
        : mision['color'] is Color
            ? mision['color'] as Color
            : const Color(0xFF7C3AED);
    final IconData icono = esDiaria
        ? Icons.event_available_rounded
        : (noCumplida || vencida)
            ? Icons.flag_outlined
            : mision['icono'] is IconData
                ? mision['icono'] as IconData
                : Icons.flag_outlined;

    String? aviso;
    Color avisoColor = const Color(0xFFBE123C);
    Color avisoFondo = const Color(0xFFFFE4E6);
    IconData avisoIcono = Icons.warning_amber_rounded;

    if (noCumplida) {
      aviso = 'No cumplida. Penalización: -${mision['penalizacion'] ?? 0} XP';
    } else if (vencida) {
      aviso = 'Tiempo agotado. Debe cerrarse como no cumplida y aplicar penalización.';
    } else if (completada && !esDiaria) {
      final fecha = mision['fecha_completada']?.toString() ?? '';
      aviso = fecha.length >= 16 ? 'Terminada a las ${fecha.substring(11, 16)}' : 'Terminada';
      avisoColor = const Color(0xFF15803D);
      avisoFondo = const Color(0xFFDCFCE7);
      avisoIcono = Icons.check_circle_outline;
    } else if (esDiaria && completada) {
      aviso = 'Lista por hoy. Mañana se reinicia.';
      avisoColor = const Color(0xFF15803D);
      avisoFondo = const Color(0xFFDCFCE7);
      avisoIcono = Icons.check_circle_outline;
    } else if (enProceso) {
      aviso = 'Puedes cumplirla hasta ${mision['fechaLimiteTexto'] ?? '--'}';
      avisoColor = const Color(0xFF047857);
      avisoFondo = const Color(0xFFD1FAE5);
      avisoIcono = Icons.play_circle_outline;
    } else if (atrasada) {
      aviso = 'Ya inició, todavía puedes cumplirla.';
      avisoColor = const Color(0xFF92400E);
      avisoFondo = const Color(0xFFFEF3C7);
      avisoIcono = Icons.error_outline;
    } else if (porAbrir) {
      aviso = 'Abre en ${mision['cuentaRegresiva'] ?? ''}';
      avisoColor = const Color(0xFF1D4ED8);
      avisoFondo = const Color(0xFFDBEAFE);
      avisoIcono = Icons.hourglass_empty_rounded;
    }

    final descripcion = (mision['descripcion'] ?? '').toString().trim();

    final contenido = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (manija != null) ...[
          manija!,
          const SizedBox(width: 2),
        ],
        Container(
          width: compacto ? 42 : 52,
          height: compacto ? 42 : 52,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colorIcono.withOpacity(0.85), colorIcono],
            ),
            borderRadius: BorderRadius.circular(compacto ? 13 : 16),
            boxShadow: [
              BoxShadow(color: colorIcono.withOpacity(0.35), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: Icon(icono, color: Colors.white, size: compacto ? 22 : 26),
        ),
        SizedBox(width: compacto ? 10 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      '${mision['categoria'] ?? 'Sin categoría'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Noche.tarjetaTextoSuave,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: estilo.pildoraFondo,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      textoEstado(),
                      style: TextStyle(
                        color: estilo.pildoraTexto,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${mision['titulo'] ?? 'Sin título'}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Noche.tarjetaTexto,
                  fontSize: compacto ? 17 : 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                descripcion.isEmpty ? 'Sin descripción' : descripcion,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Noche.tarjetaTextoSuave,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: esDiaria
                    ? [
                        _chipFecha(Icons.schedule_rounded, 'Hora ${mision['horaInicio'] ?? '--:--'}'),
                        _chipFecha(Icons.event_repeat_rounded, '${mision['fechaFinTexto'] ?? 'Hoy'}'),
                      ]
                    : [
                        _chipFecha(Icons.calendar_today_outlined, 'Inicio ${mision['fechaInicioTexto'] ?? '--'}'),
                        _chipFecha(Icons.flag_outlined, 'Final ${mision['fechaFinTexto'] ?? '--'}'),
                      ],
              ),
              if (aviso != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: avisoFondo,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(avisoIcono, size: 16, color: avisoColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          aviso,
                          style: TextStyle(
                            color: avisoColor,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (subsTotal > 0) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.checklist_rounded, size: 17, color: Color(0xFF7C3AED)),
                    const SizedBox(width: 5),
                    Text(
                      'Submisiones $subsHechas/$subsTotal',
                      style: const TextStyle(
                        color: Color(0xFF6D28D9),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: subsTotal == 0 ? 0 : subsHechas / subsTotal,
                          minHeight: 7,
                          backgroundColor: const Color(0xFFE9E5FF),
                          valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (orden != null && !esDiaria)
                          _chipDato(Icons.format_list_numbered_rounded, '#$orden', const Color(0xFF4338CA), const Color(0xFFE0E7FF)),
                        if (!esDiaria)
                          _chipDato(Icons.priority_high_rounded, prioridadTexto, prioridadColor, prioridadColor.withOpacity(0.12)),
                        _chipDato(Icons.bolt_rounded, '+$xp XP', const Color(0xFFB45309), const Color(0xFFFEF3C7)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _botonAccion(
                    esDiaria: esDiaria,
                    completada: completada,
                    cerrada: noCumplida || vencida,
                    bloqueada: porAbrir || futura,
                    subsPendientes: subsPendientes,
                    subsTotal: subsTotal,
                    subsHechas: subsHechas,
                  ),
                  if (!esDiaria) ...[
                    const SizedBox(width: 6),
                    _menu(
                      completada: completada,
                      cerrada: noCumplida || vencida,
                      orden: orden,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.22),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: estilo.fondo,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: InkWell(
            onTap: esDiaria ? null : onTap,
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(compacto ? 12 : 18, 14, compacto ? 10 : 14, 12),
                  child: contenido,
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 5, color: estilo.franja),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chipFecha(IconData icono, String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9FE).withOpacity(0.9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: const Color(0xFF6D28D9)),
          const SizedBox(width: 5),
          Text(
            texto,
            style: const TextStyle(
              color: Color(0xFF5B21B6),
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipDato(IconData icono, String texto, Color color, Color fondo) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 15, color: color),
          const SizedBox(width: 4),
          Text(
            texto,
            style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  Widget _botonAccion({
    required bool esDiaria,
    required bool completada,
    required bool cerrada,
    required bool bloqueada,
    required int subsPendientes,
    required int subsTotal,
    required int subsHechas,
  }) {
    Color color = const Color(0xFF7C3AED);
    IconData icono = Icons.check_rounded;
    String texto = esDiaria ? 'Cumplir' : 'Completar';
    VoidCallback? accion = onCompletar;

    if (completada) {
      color = const Color(0xFF16A34A);
      icono = Icons.done_all_rounded;
      texto = esDiaria ? 'Cumplida' : 'Lista';
      accion = null;
    } else if (cerrada) {
      color = const Color(0xFFF59E0B);
      icono = Icons.edit_calendar_rounded;
      texto = 'Cambiar fecha de terminado';
      accion = onCambiarFecha;
    } else if (bloqueada) {
      color = const Color(0xFF94A3B8);
      icono = Icons.lock_outline_rounded;
      texto = 'Bloqueada';
      accion = null;
    } else if (subsPendientes > 0) {
      icono = Icons.checklist_rounded;
      texto = 'Submisiones $subsHechas/$subsTotal';
      accion = onTap;
    } else if (!puedeCompletar) {
      accion = null;
      color = const Color(0xFF94A3B8);
    }

    final soloIcono = compacto;

    return Material(
      color: color,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: accionando ? null : accion,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: soloIcono ? 16 : 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (accionando)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                )
              else
                Icon(icono, color: Colors.white, size: 19),
              if (!soloIcono) ...[
                const SizedBox(width: 6),
                Text(
                  texto,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _menu({
    required bool completada,
    required bool cerrada,
    required int? orden,
  }) {
    final pendiente = !completada && !cerrada;

    return PopupMenuButton<String>(
      tooltip: 'Más opciones',
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: onMenu,
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'detalle',
          child: ListTile(
            dense: true,
            leading: Icon(Icons.sticky_note_2_outlined),
            title: Text('Notas, IA y submisiones'),
          ),
        ),
        if (pendiente)
          PopupMenuItem(
            value: 'prioridad',
            child: ListTile(
              dense: true,
              leading: const Icon(Icons.format_list_numbered_rounded),
              title: Text(orden == null ? 'Agregar a prioridades' : 'Cambiar lugar (#$orden)'),
            ),
          ),
        if (pendiente && orden != null)
          const PopupMenuItem(
            value: 'quitar_prioridad',
            child: ListTile(
              dense: true,
              leading: Icon(Icons.remove_circle_outline, color: Color(0xFFE11D48)),
              title: Text('Quitar de prioridades'),
            ),
          ),
        if (!completada)
          const PopupMenuItem(
            value: 'fecha',
            child: ListTile(
              dense: true,
              leading: Icon(Icons.edit_calendar_outlined),
              title: Text('Cambiar fecha de terminado'),
            ),
          ),
        if (pendiente && puedeCompletar)
          const PopupMenuItem(
            value: 'completar',
            child: ListTile(
              dense: true,
              leading: Icon(Icons.check_circle_outline, color: Color(0xFF16A34A)),
              title: Text('Completar'),
            ),
          ),
      ],
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFE4DEFF)),
        ),
        child: const Icon(Icons.more_horiz_rounded, color: Noche.tarjetaTexto),
      ),
    );
  }
}

class BarraGradiente extends StatelessWidget {
  final double valor;
  final double alto;

  const BarraGradiente({super.key, required this.valor, this.alto = 12});

  @override
  Widget build(BuildContext context) {
    final v = valor.isNaN ? 0.0 : (valor < 0 ? 0.0 : (valor > 1 ? 1.0 : valor));

    return Container(
      height: alto,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: v,
          heightFactor: 1,
          child: Container(
            decoration: BoxDecoration(
              gradient: Noche.barraXp,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(color: Noche.morado.withOpacity(0.7), blurRadius: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AnilloProgreso extends StatelessWidget {
  final double valor;
  final double tamano;

  const AnilloProgreso({super.key, required this.valor, this.tamano = 100});

  @override
  Widget build(BuildContext context) {
    final v = valor.isNaN ? 0.0 : (valor < 0 ? 0.0 : (valor > 1 ? 1.0 : valor));

    return SizedBox(
      width: tamano,
      height: tamano,
      child: CustomPaint(
        painter: _AnilloPainter(v),
        child: Center(
          child: Text(
            '${(v * 100).round()}%',
            style: TextStyle(
              color: Colors.white,
              fontSize: tamano * 0.24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _AnilloPainter extends CustomPainter {
  final double valor;

  _AnilloPainter(this.valor);

  @override
  void paint(Canvas canvas, Size size) {
    final grosor = size.width * 0.11;
    final centro = size.center(Offset.zero);
    final radio = (size.width - grosor) / 2;
    final rect = Rect.fromCircle(center: centro, radius: radio);

    canvas.drawCircle(
      centro,
      radio,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor
        ..color = Colors.white.withOpacity(0.12),
    );

    if (valor <= 0) return;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * valor,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 1.5,
          colors: [Color(0xFF22D3EE), Color(0xFF34D399), Color(0xFF22D3EE)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _AnilloPainter oldDelegate) => oldDelegate.valor != valor;
}

class BarrasSemana extends StatelessWidget {
  final List<int> valores;

  const BarrasSemana({super.key, required this.valores});

  @override
  Widget build(BuildContext context) {
    final lista = valores.isEmpty ? List<int>.filled(7, 0) : valores;
    final maximo = lista.fold<int>(1, (a, b) => b > a ? b : a);

    return SizedBox(
      width: 76,
      height: 46,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(lista.length, (i) {
          final esHoy = i == lista.length - 1;
          final alto = 6 + 40 * (lista[i] / maximo);

          return Container(
            width: 7,
            height: alto,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: esHoy
                    ? const [Color(0xFF3B82F6), Color(0xFFA78BFA)]
                    : [
                        const Color(0xFF3B82F6).withOpacity(0.55),
                        const Color(0xFF8B5CF6).withOpacity(0.55),
                      ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
