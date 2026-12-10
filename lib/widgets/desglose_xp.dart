import 'package:flutter/material.dart';

import '../config/juego.dart';
import '../config/night_theme.dart';

/// Muestra de dónde salió la XP (y las monedas) que ganaste al completar algo.
/// [desglose] es el objeto `desglose` que regresa la API al completar.
Future<void> mostrarDesgloseXp(
  BuildContext context,
  dynamic desglose, {
  String? titulo,
  String? nombreMision,
}) async {
  if (desglose is! Map) return;

  final d = Map<String, dynamic>.from(desglose);

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: _DesgloseXp(
          desglose: d,
          titulo: titulo ?? (d['tipo'] == 'diaria' ? '¡Vida diaria cumplida!' : '¡Misión completada!'),
          nombreMision: nombreMision,
          onCerrar: () => Navigator.pop(dialogContext),
        ),
      ),
    ),
  );
}

class _DesgloseXp extends StatelessWidget {
  final Map<String, dynamic> desglose;
  final String titulo;
  final String? nombreMision;
  final VoidCallback onCerrar;

  const _DesgloseXp({
    required this.desglose,
    required this.titulo,
    required this.onCerrar,
    this.nombreMision,
  });

  static int _entero(dynamic v) => Juego.entero(v);

  static List<Map<String, dynamic>> _lista(dynamic raw) {
    if (raw is! List) return [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static (IconData, Color) _estilo(String id) {
    switch (id) {
      case 'base':
        return (Icons.flag_rounded, const Color(0xFFA78BFA));
      case 'mascotas':
        return (Icons.pets, const Color(0xFF34D399));
      case 'panuelo':
        return (Icons.style_rounded, const Color(0xFFFACC15));
      case 'collar':
        return (Icons.diamond_rounded, const Color(0xFFF97316));
      case 'pelota':
        return (Icons.sports_baseball_rounded, const Color(0xFF38BDF8));
      case 'x2':
        return (Icons.close_rounded, const Color(0xFFF472B6));
      case 'meta_dia':
        return (Icons.track_changes_rounded, const Color(0xFF22D3EE));
      default:
        return (Icons.bolt_rounded, const Color(0xFFC4B5FD));
    }
  }

  static String? _imagenObjeto(String id) {
    if (id == 'panuelo' || id == 'collar' || id == 'pelota') return Juego.imagenObjeto(id);
    return null;
  }

  Widget _fila(Map<String, dynamic> l, {bool destacada = false}) {
    final id = '${l['id'] ?? ''}';
    final (icono, color) = _estilo(id);
    final imagen = _imagenObjeto(id);
    final nota = l['nota']?.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(destacada ? 0.18 : 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: color.withOpacity(0.18), shape: BoxShape.circle),
            child: imagen != null ? Image.asset(imagen) : Icon(icono, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l['concepto'] ?? ''}',
                  style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w900),
                ),
                if (nota != null && nota.isNotEmpty)
                  Text(
                    nota,
                    style: const TextStyle(color: Noche.textoSuave, fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '+${Juego.miles(_entero(l['exp']))} XP',
            style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lineas = _lista(desglose['lineas']);
    final extras = _lista(desglose['extras']);
    final monedas = _lista(desglose['monedas']);
    final expMision = _entero(desglose['exp_mision']);
    final expTotal = _entero(desglose['exp_total']);
    final monedasTotal = _entero(desglose['monedas_total']);
    final alto = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(maxHeight: alto * 0.86),
      decoration: Noche.panelDecoracion(radio: 28, borde: const Color(0xFFFACC15)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
            child: Column(
              children: [
                const Icon(Icons.celebration_rounded, color: Color(0xFFFACC15), size: 40),
                const SizedBox(height: 6),
                Text(
                  titulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                ),
                if (nombreMision != null && nombreMision!.isNotEmpty)
                  Text(
                    nombreMision!,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Noche.textoSuave, fontWeight: FontWeight.w700),
                  ),
                const SizedBox(height: 10),
                Text(
                  '+${Juego.miles(expTotal)} XP',
                  style: const TextStyle(color: Color(0xFF34D399), fontSize: 34, fontWeight: FontWeight.w900),
                ),
                if (monedasTotal > 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: 22, height: 22, child: Image.asset(Juego.moneda)),
                      const SizedBox(width: 6),
                      Text(
                        '+$monedasTotal ${monedasTotal == 1 ? 'moneda' : 'monedas'}',
                        style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Así se repartió tu XP',
                    style: TextStyle(color: Noche.lila, fontSize: 13, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  ...lineas.map((l) => _fila(l, destacada: l['id'] == 'x2')),
                  if (extras.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Text(
                            'Subtotal de la misión',
                            style: TextStyle(color: Noche.textoSuave, fontWeight: FontWeight.w800),
                          ),
                          const Spacer(),
                          Text(
                            '${Juego.miles(expMision)} XP',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Extras',
                      style: TextStyle(color: Noche.lila, fontSize: 13, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    ...extras.map((l) => _fila(l, destacada: true)),
                  ],
                  if (monedas.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Monedas',
                      style: TextStyle(color: Noche.lila, fontSize: 13, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    ...monedas.map((m) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            SizedBox(width: 22, height: 22, child: Image.asset(Juego.moneda)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${m['concepto'] ?? ''}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                              ),
                            ),
                            Text(
                              '+${_entero(m['monedas'])}',
                              style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Noche.moradoFuerte,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: onCerrar,
                child: const Text('¡Genial!', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
