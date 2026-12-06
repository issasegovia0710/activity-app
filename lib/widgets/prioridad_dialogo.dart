import 'package:flutter/material.dart';

import '../config/night_theme.dart';
import '../services/api_service.dart';

int? leerOrdenPrioridad(dynamic valor) {
  final numero = int.tryParse('${valor ?? ''}'.trim());
  if (numero == null || numero < 1) return null;
  return numero;
}

/// ¿Se le puede poner número de prioridad? Solo a misiones pendientes
/// (también a las que ya pasaron su fecha pero siguen pendientes).
bool sePuedePriorizar(Map<String, dynamic> mision) {
  if (mision['esDiaria'] == true) return false;
  final estatus = (mision['estatus'] ?? '').toString().trim().toLowerCase();
  return estatus.isEmpty || estatus == 'pendiente' || estatus == 'activa' || estatus == 'activo';
}

/// Diálogo para poner, cambiar o quitar el número de prioridad de una misión.
/// Guarda en el servidor y regresa true si hubo cambio.
Future<bool> gestionarPrioridad(
  BuildContext context,
  Map<String, dynamic> mision, {
  int? siguienteLugar,
}) async {
  final id = mision['id'];
  if (id == null || !sePuedePriorizar(mision)) return false;

  final actual = leerOrdenPrioridad(mision['orden_prioridad']);
  final controller = TextEditingController(
    text: '${actual ?? siguienteLugar ?? 1}',
  );

  final resultado = await showDialog<Map<String, dynamic>>(
    context: context,
    builder: (dialogContext) {
      String? errorTexto;

      return StatefulBuilder(
        builder: (context, setLocalState) {
          void guardar() {
            final valor = int.tryParse(controller.text.trim());

            if (valor == null || valor < 1) {
              setLocalState(() => errorTexto = 'Escribe un número desde 1.');
              return;
            }

            Navigator.pop(dialogContext, {'accion': 'guardar', 'valor': valor});
          }

          Widget atajo(String texto, int valor) {
            return ActionChip(
              label: Text(texto, style: const TextStyle(fontWeight: FontWeight.w800)),
              onPressed: () {
                controller.text = '$valor';
                guardar();
              },
            );
          }

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: Text(
              actual == null ? 'Agregar a prioridades' : 'Prioridad #$actual',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            content: SizedBox(
              width: 340,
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
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      atajo('Primero (#1)', 1),
                      if (siguienteLugar != null && siguienteLugar > 1)
                        atajo('Al final (#$siguienteLugar)', siguienteLugar),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '1 es lo que harás primero. Si el lugar ya está ocupado, las demás se recorren solas.',
                    style: TextStyle(color: Noche.tarjetaTextoSuave, fontSize: 12, height: 1.35),
                  ),
                ],
              ),
            ),
            actions: [
              if (actual != null)
                TextButton.icon(
                  onPressed: () => Navigator.pop(dialogContext, {'accion': 'quitar'}),
                  icon: const Icon(Icons.remove_circle_outline),
                  label: const Text('Quitar'),
                  style: TextButton.styleFrom(foregroundColor: const Color(0xFFE11D48)),
                ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Noche.moradoFuerte),
                onPressed: guardar,
                child: const Text('Guardar', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          );
        },
      );
    },
  );

  controller.dispose();

  if (resultado == null) return false;

  final valor = resultado['accion'] == 'quitar' ? null : resultado['valor'];

  try {
    await ApiService.put('/actividades/$id/orden-prioridad', {'orden_prioridad': valor});

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF312E81),
          content: Text(
            valor == null ? 'Se quitó de tus prioridades.' : 'Quedó en prioridades como #$valor.',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      );
    }

    return true;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFB91C1C),
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
    return false;
  }
}

/// Chip de prioridad que se puede tocar: muestra "#n" o "+ Prioridad".
class ChipPrioridad extends StatelessWidget {
  final int? orden;
  final VoidCallback? onTap;

  const ChipPrioridad({super.key, required this.orden, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tiene = orden != null;

    return Material(
      color: tiene ? const Color(0xFFE0E7FF) : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: tiene ? const Color(0xFFC7D2FE) : const Color(0xFFA5B4FC),
          width: 1.2,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                tiene ? Icons.format_list_numbered_rounded : Icons.add_rounded,
                size: 15,
                color: const Color(0xFF4338CA),
              ),
              const SizedBox(width: 4),
              Text(
                tiene ? '#$orden' : 'Prioridad',
                style: const TextStyle(
                  color: Color(0xFF4338CA),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
