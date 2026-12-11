import 'package:flutter/material.dart';

import '../config/night_theme.dart';
import '../services/api_service.dart';
import 'ia_redaccion.dart';
import 'prioridad_dialogo.dart';
import 'texto_dialogo.dart';
import 'desglose_xp.dart';

/// Abre el detalle de una misión: notas (con IA) y submisiones.
/// Regresa 'completar' si el usuario pidió completar la misión.
Future<String?> abrirDetalleMision(
  BuildContext context,
  Map<String, dynamic> mision,
) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 680),
    builder: (_) => MisionDetalleSheet(mision: mision),
  );
}

class MisionDetalleSheet extends StatefulWidget {
  final Map<String, dynamic> mision;

  const MisionDetalleSheet({super.key, required this.mision});

  @override
  State<MisionDetalleSheet> createState() => _MisionDetalleSheetState();
}

class _MisionDetalleSheetState extends State<MisionDetalleSheet> {
  late final TextEditingController notasController;
  final TextEditingController nuevaController = TextEditingController();

  List<Map<String, dynamic>> submisiones = [];
  bool cargando = false;
  bool guardandoNotas = false;
  bool notasCambiadas = false;
  bool misionCompletada = false;
  int? idAccionando;
  String? aviso;

  int get id => int.tryParse('${widget.mision['id']}') ?? 0;

  bool get editable {
    if (misionCompletada) return false;
    final estatus = (widget.mision['estatus'] ?? '').toString().toLowerCase();
    return estatus.isEmpty ||
        estatus == 'pendiente' ||
        estatus == 'activa' ||
        estatus == 'activo';
  }

  @override
  void initState() {
    super.initState();
    final descripcion = widget.mision['descripcion']?.toString() ?? '';
    notasController = TextEditingController(text: descripcion);

    final iniciales = widget.mision['submisiones'];
    if (iniciales is List) {
      submisiones = iniciales
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    cargarSubmisiones();
  }

  @override
  void dispose() {
    notasController.dispose();
    nuevaController.dispose();
    super.dispose();
  }

  String limpiarError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void aplicarRespuesta(dynamic response) {
    if (response is! Map) return;

    final lista = response['submisiones'];
    if (lista is List) {
      submisiones = lista
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    if (response['mision_completada'] == true) {
      misionCompletada = true;
      final xp = response['exp_ganada'] ?? 0;
      final bono = response['bono_mascota_porcentaje'] ?? 0;
      aviso = bono != null && bono.toString() != '0'
          ? '¡Misión completada! Ganaste +$xp XP (incluye +$bono% de tu mascota).'
          : '¡Misión completada! Ganaste +$xp XP.';

      final monedas = int.tryParse('${response['monedas_ganadas'] ?? 0}') ?? 0;
      if (monedas > 0) aviso = '$aviso +$monedas 🪙';

      final meta = response['meta_dia'];
      if (meta is Map && (int.tryParse('${meta['bonos_nuevos'] ?? 0}') ?? 0) > 0) {
        aviso = '$aviso 🎯 ¡Meta de misiones! +${meta['exp_bono_ganada']} XP +${meta['monedas_bono_ganadas']} 🪙';
      }
    }
  }

  Future<void> cargarSubmisiones() async {
    if (id == 0) return;

    setState(() => cargando = true);

    try {
      final response = await ApiService.get('/actividades/$id/submisiones');
      if (!mounted) return;
      setState(() => aplicarRespuesta(response));
    } catch (_) {
      // Si falla se quedan las que venían con la misión.
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  Future<void> alternar(Map<String, dynamic> sub) async {
    if (!editable) return;
    final subId = int.tryParse('${sub['id']}') ?? 0;
    final completada = sub['completada'] == true;

    setState(() {
      idAccionando = subId;
      sub['completada'] = !completada; // respuesta optimista
    });

    try {
      final response = await ApiService.put(
        '/actividades/submisiones/$subId',
        {'completada': !completada},
      );
      if (!mounted) return;
      setState(() => aplicarRespuesta(response));

      // Si con esta submisión se completó la misión, enseña cómo se repartió la XP.
      if (response is Map && response['mision_completada'] == true && response['desglose'] is Map) {
        mostrarDesgloseXp(context, response['desglose'], nombreMision: widget.mision['nombre']?.toString());
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => sub['completada'] = completada);
      mostrarError(limpiarError(error));
    } finally {
      if (mounted) setState(() => idAccionando = null);
    }
  }

  Future<void> agregar() async {
    final nombre = nuevaController.text.trim();
    if (nombre.isEmpty || !editable) return;

    setState(() => cargando = true);

    try {
      final response = await ApiService.post(
        '/actividades/$id/submisiones',
        {'nombre': nombre},
      );
      if (!mounted) return;
      nuevaController.clear();
      setState(() => aplicarRespuesta(response));
    } catch (error) {
      mostrarError(limpiarError(error));
    } finally {
      if (mounted) setState(() => cargando = false);
    }
  }

  Future<void> renombrar(Map<String, dynamic> sub) async {
    if (!editable) return;
    final subId = int.tryParse('${sub['id']}') ?? 0;

    final nuevo = await pedirTexto(
      context,
      titulo: 'Editar submisión',
      inicial: '${sub['nombre'] ?? ''}',
      hint: 'Ej. Revisar correos',
    );

    if (nuevo == null || !mounted) return;

    final anterior = sub['nombre'];

    setState(() {
      idAccionando = subId;
      sub['nombre'] = nuevo; // respuesta optimista
    });

    try {
      final response = await ApiService.put('/actividades/submisiones/$subId', {'nombre': nuevo});
      if (!mounted) return;
      setState(() => aplicarRespuesta(response));
    } catch (error) {
      if (!mounted) return;
      setState(() => sub['nombre'] = anterior);
      mostrarError(limpiarError(error));
    } finally {
      if (mounted) setState(() => idAccionando = null);
    }
  }

  Future<void> eliminar(Map<String, dynamic> sub) async {
    if (!editable) return;
    final subId = int.tryParse('${sub['id']}') ?? 0;

    setState(() => idAccionando = subId);

    try {
      final response = await ApiService.delete('/actividades/submisiones/$subId');
      if (!mounted) return;
      setState(() => aplicarRespuesta(response));
    } catch (error) {
      mostrarError(limpiarError(error));
    } finally {
      if (mounted) setState(() => idAccionando = null);
    }
  }

  Future<void> guardarNotas() async {
    setState(() => guardandoNotas = true);

    try {
      await ApiService.put(
        '/actividades/$id/descripcion',
        {'descripcion': notasController.text.trim()},
      );
      if (!mounted) return;
      setState(() {
        notasCambiadas = false;
        widget.mision['descripcion'] = notasController.text.trim();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Notas guardadas'),
        ),
      );
    } catch (error) {
      mostrarError(limpiarError(error));
    } finally {
      if (mounted) setState(() => guardandoNotas = false);
    }
  }

  Future<void> cambiarPrioridad() async {
    final cambio = await gestionarPrioridad(context, widget.mision);
    if (!cambio || !mounted) return;

    try {
      final response = await ApiService.get('/actividades/$id');
      if (!mounted) return;
      if (response is Map && response['actividad'] is Map) {
        setState(() {
          widget.mision['orden_prioridad'] = response['actividad']['orden_prioridad'];
        });
      }
    } catch (_) {}
  }

  void mostrarError(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFFB91C1C),
        content: Text(mensaje),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titulo = (widget.mision['titulo'] ?? widget.mision['nombre'] ?? 'Misión').toString();
    final categoria = (widget.mision['categoria'] ?? widget.mision['tipo'] ?? '').toString();
    final total = submisiones.length;
    final hechas = submisiones.where((s) => s['completada'] == true).length;
    final pendientes = total - hechas;
    final xp = widget.mision['xp'] ?? widget.mision['valor_exp'] ?? 0;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDDD6FE),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (categoria.isNotEmpty)
                Text(
                  categoria,
                  style: const TextStyle(
                    color: Noche.tarjetaTextoSuave,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              Text(
                titulo,
                style: const TextStyle(
                  color: Noche.tarjetaTexto,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _chip(Icons.flash_on, '+$xp XP', const Color(0xFFB45309), const Color(0xFFFEF3C7)),
                  if (widget.mision['fechaInicioTexto'] != null && widget.mision['esDiaria'] != true)
                    _chip(Icons.calendar_today_outlined, 'Inicio ${widget.mision['fechaInicioTexto']}', Noche.moradoFuerte, const Color(0xFFEDE9FE)),
                  if (widget.mision['fechaFinTexto'] != null && widget.mision['esDiaria'] != true)
                    _chip(Icons.flag_outlined, 'Final ${widget.mision['fechaFinTexto']}', Noche.moradoFuerte, const Color(0xFFEDE9FE)),
                ],
              ),
              if (editable && sePuedePriorizar(widget.mision)) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text(
                      'Prioridad:',
                      style: TextStyle(
                        color: Noche.tarjetaTextoSuave,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChipPrioridad(
                      orden: leerOrdenPrioridad(widget.mision['orden_prioridad']),
                      onTap: cambiarPrioridad,
                    ),
                  ],
                ),
              ],
              if (aviso != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFD1FAE5), Color(0xFFE0E7FF)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events, color: Color(0xFF047857)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          aviso!,
                          style: const TextStyle(
                            color: Color(0xFF065F46),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),

              // ---------- Notas ----------
              Row(
                children: [
                  const Icon(Icons.sticky_note_2_outlined, color: Noche.moradoFuerte, size: 20),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Notas',
                      style: TextStyle(
                        color: Noche.tarjetaTexto,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  BotonRedactarIA(
                    controller: notasController,
                    titulo: () => titulo,
                    onCambio: (_) => setState(() => notasCambiadas = true),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: notasController,
                minLines: 3,
                maxLines: 10,
                onChanged: (_) {
                  if (!notasCambiadas) setState(() => notasCambiadas = true);
                },
                decoration: InputDecoration(
                  hintText: 'Escribe tus notas como salgan; la IA te ayuda a dejarlas claras.',
                  filled: true,
                  fillColor: const Color(0xFFF8F7FF),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
                  ),
                ),
              ),
              if (notasCambiadas) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Noche.moradoFuerte),
                    onPressed: guardandoNotas ? null : guardarNotas,
                    icon: guardandoNotas
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Guardar notas', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
              const SizedBox(height: 22),

              // ---------- Submisiones ----------
              Row(
                children: [
                  const Icon(Icons.checklist_rounded, color: Noche.moradoFuerte, size: 21),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      total == 0 ? 'Submisiones' : 'Submisiones  $hechas/$total',
                      style: const TextStyle(
                        color: Noche.tarjetaTexto,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (cargando)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Noche.morado),
                    ),
                ],
              ),
              if (total > 0) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : hechas / total,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFEDE9FE),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                total == 0
                    ? 'Divide la misión en pasos. Cuando termines todos, la misión se completa sola.'
                    : pendientes == 0
                        ? 'Todas las submisiones están hechas.'
                        : 'Te faltan $pendientes. Al marcar la última, la misión se completa sola.',
                style: const TextStyle(
                  color: Noche.tarjetaTextoSuave,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              ...submisiones.map((sub) {
                final subId = int.tryParse('${sub['id']}') ?? 0;
                final hecha = sub['completada'] == true;
                final accionando = idAccionando == subId;

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: hecha ? const Color(0xFFECFDF5) : const Color(0xFFF8F7FF),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: hecha ? const Color(0xFFA7F3D0) : const Color(0xFFE9E5FF),
                    ),
                  ),
                  child: ListTile(
                    dense: true,
                    onTap: editable && !accionando ? () => alternar(sub) : null,
                    leading: accionando
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Noche.morado),
                          )
                        : Icon(
                            hecha ? Icons.check_circle : Icons.radio_button_unchecked,
                            color: hecha ? const Color(0xFF10B981) : const Color(0xFFA78BFA),
                          ),
                    title: Text(
                      '${sub['nombre'] ?? ''}',
                      style: TextStyle(
                        color: hecha ? const Color(0xFF047857) : Noche.tarjetaTexto,
                        fontWeight: FontWeight.w800,
                        decoration: hecha ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    trailing: editable
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Editar texto',
                                icon: const Icon(Icons.edit_outlined, size: 18, color: Color(0xFF8B5CF6)),
                                onPressed: accionando ? null : () => renombrar(sub),
                              ),
                              IconButton(
                                tooltip: 'Quitar',
                                icon: const Icon(Icons.close, size: 18, color: Color(0xFF9CA3AF)),
                                onPressed: accionando ? null : () => eliminar(sub),
                              ),
                            ],
                          )
                        : null,
                  ),
                );
              }),
              if (editable) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: nuevaController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => agregar(),
                        decoration: InputDecoration(
                          hintText: 'Nueva submisión...',
                          isDense: true,
                          filled: true,
                          fillColor: const Color(0xFFF8F7FF),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: Noche.moradoFuerte),
                      onPressed: cargando ? null : agregar,
                      icon: const Icon(Icons.add, color: Colors.white),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              if (editable && widget.mision['puedeCompletar'] == true && pendientes == 0)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => Navigator.pop(context, 'completar'),
                    icon: const Icon(Icons.check),
                    label: const Text('Completar misión', style: TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cerrar', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icono, String texto, Color color, Color fondo) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: color),
          const SizedBox(width: 4),
          Text(texto, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}
