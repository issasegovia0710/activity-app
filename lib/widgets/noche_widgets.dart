import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/night_theme.dart';
import 'prioridad_dialogo.dart';

/// Encabezado de pantalla con el estilo noche: botón atrás, ícono, título y acciones.
class EncabezadoNoche extends StatelessWidget {
  final String titulo;
  final String? subtitulo;
  final IconData icono;
  final VoidCallback? onAtras;
  final List<Widget> acciones;

  const EncabezadoNoche({
    super.key,
    required this.titulo,
    required this.icono,
    this.subtitulo,
    this.onAtras,
    this.acciones = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          BotonRedondoNoche(
            icono: Icons.arrow_back_rounded,
            tooltip: 'Regresar',
            onTap: onAtras ?? () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 12),
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFA78BFA), Color(0xFF6D28D9)],
              ),
              boxShadow: [
                BoxShadow(color: Noche.morado.withOpacity(0.5), blurRadius: 14),
              ],
            ),
            child: Icon(icono, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                if (subtitulo != null)
                  Text(
                    subtitulo!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Noche.textoSuave,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          for (final accion in acciones) ...[
            const SizedBox(width: 8),
            accion,
          ],
        ],
      ),
    );
  }
}

/// Botón redondo translúcido (recargar, regresar, etc.).
class BotonRedondoNoche extends StatelessWidget {
  final IconData icono;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool cargando;
  final Color? color;

  const BotonRedondoNoche({
    super.key,
    required this.icono,
    this.onTap,
    this.tooltip,
    this.cargando = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final boton = Material(
      color: (color ?? const Color(0xFF2A2270)).withOpacity(0.9),
      shape: CircleBorder(side: BorderSide(color: Noche.borde.withOpacity(0.6))),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: cargando ? null : onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: cargando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                  )
                : Icon(icono, color: Colors.white, size: 22),
          ),
        ),
      ),
    );

    if (tooltip == null) return boton;
    return Tooltip(message: tooltip, child: boton);
  }
}

/// Botón principal morado con degradado.
class BotonNoche extends StatelessWidget {
  final String texto;
  final IconData? icono;
  final VoidCallback? onTap;
  final Color? color;
  final bool expandido;

  const BotonNoche({
    super.key,
    required this.texto,
    this.icono,
    this.onTap,
    this.color,
    this.expandido = false,
  });

  @override
  Widget build(BuildContext context) {
    final base = color ?? Noche.moradoFuerte;
    final activo = onTap != null;

    return Opacity(
      opacity: activo ? 1 : 0.55,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: LinearGradient(colors: [base.withOpacity(0.85), base]),
          boxShadow: [
            BoxShadow(color: base.withOpacity(0.40), blurRadius: 14, offset: const Offset(0, 5)),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                mainAxisSize: expandido ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icono != null) ...[
                    Icon(icono, color: Colors.white, size: 19),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      texto,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Panel translúcido estilo noche.
class PanelNoche extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radio;
  final Color? borde;

  const PanelNoche({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radio = 22,
    this.borde,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: Noche.panelDecoracion(radio: radio, borde: borde),
      child: child,
    );
  }
}

/// Tarjeta informativa: ícono con degradado + título y texto claros.
class TarjetaInfoNoche extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String texto;
  final Color color;
  final Widget? accion;

  const TarjetaInfoNoche({
    super.key,
    required this.icono,
    required this.titulo,
    required this.texto,
    this.color = const Color(0xFF8B5CF6),
    this.accion,
  });

  @override
  Widget build(BuildContext context) {
    return PanelNoche(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color.withOpacity(0.75), color],
              ),
            ),
            child: Icon(icono, color: Colors.white, size: 25),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  texto,
                  style: const TextStyle(
                    color: Noche.textoSuave,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (accion != null) ...[
            const SizedBox(width: 10),
            accion!,
          ],
        ],
      ),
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
  final VoidCallback? onPrioridad;

  /// Multiplicadores x2 que tiene el usuario (de la ruleta de la tortuga).
  final int multiplicadoresDisponibles;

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
    this.onPrioridad,
    this.multiplicadoresDisponibles = 0,
  });

  bool get _tieneX2 => int.tryParse('${mision['multiplicador'] ?? 1}') == 2;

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
    final orden = leerOrdenPrioridad(mision['orden_prioridad']);
    final priorizable = sePuedePriorizar(mision);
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
                        if (!esDiaria && (orden != null || priorizable))
                          ChipPrioridad(
                            orden: orden,
                            onTap: priorizable ? onPrioridad : null,
                          ),
                        if (!esDiaria)
                          _chipDato(Icons.priority_high_rounded, prioridadTexto, prioridadColor, prioridadColor.withOpacity(0.12)),
                        _chipDato(Icons.bolt_rounded, '+$xp XP', const Color(0xFFB45309), const Color(0xFFFEF3C7)),
                        if (!esDiaria && _tieneX2)
                          _chipDato(Icons.close_rounded, 'x2 XP', const Color(0xFFBE185D), const Color(0xFFFCE7F3)),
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
                      priorizable: priorizable,
                      esDiaria: esDiaria,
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
    required bool priorizable,
    bool esDiaria = false,
  }) {
    final pendiente = !completada && !cerrada;
    final puedeX2 = pendiente && !esDiaria && !_tieneX2 && multiplicadoresDisponibles > 0;
    final puedeQuitarX2 = pendiente && !esDiaria && _tieneX2;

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
        if (priorizable)
          PopupMenuItem(
            value: 'prioridad',
            child: ListTile(
              dense: true,
              leading: const Icon(Icons.format_list_numbered_rounded),
              title: Text(orden == null ? 'Agregar a prioridades' : 'Cambiar lugar (#$orden)'),
            ),
          ),
        if (priorizable && orden != null)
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
        if (puedeX2)
          PopupMenuItem(
            value: 'usar_x2',
            child: ListTile(
              dense: true,
              leading: const Icon(Icons.close_rounded, color: Color(0xFFDB2777)),
              title: Text('Usar multiplicador x2 ($multiplicadoresDisponibles)'),
            ),
          ),
        if (puedeQuitarX2)
          const PopupMenuItem(
            value: 'quitar_x2',
            child: ListTile(
              dense: true,
              leading: Icon(Icons.undo_rounded, color: Color(0xFFDB2777)),
              title: Text('Quitar x2 (te lo regresa)'),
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
