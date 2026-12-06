import 'package:flutter/material.dart';

import '../config/night_theme.dart';
import '../services/api_service.dart';

/// Envía las notas a la IA del servidor y deja elegir entre el texto original y el redactado.
/// Regresa el texto elegido, o null si se canceló.
Future<String?> redactarConIA(
  BuildContext context, {
  required String texto,
  String? titulo,
}) async {
  final notas = texto.trim();

  if (notas.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Escribe primero tus notas y luego pídele a la IA que las redacte.'),
      ),
    );
    return null;
  }

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _DialogoCargandoIA(),
  );

  String? redactado;
  String? error;

  try {
    final response = await ApiService.post('/ia/redactar', {
      'texto': notas,
      if (titulo != null && titulo.trim().isNotEmpty) 'titulo': titulo.trim(),
    });

    if (response is Map && response['texto_redactado'] != null) {
      redactado = response['texto_redactado'].toString();
    } else {
      error = 'La IA no regresó texto.';
    }
  } catch (e) {
    error = e.toString().replaceFirst('Exception: ', '');
  }

  if (!context.mounted) return null;
  Navigator.of(context, rootNavigator: true).pop();

  if (redactado == null) {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('No se pudo redactar'),
        content: Text(error ?? 'Intenta de nuevo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
    return null;
  }

  final textoFinal = redactado;

  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      final controller = TextEditingController(text: textoFinal);

      return AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Noche.morado),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Redacción con IA',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tus notas',
                  style: TextStyle(
                    color: Noche.tarjetaTextoSuave,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F2FF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    notas,
                    style: const TextStyle(
                      color: Noche.tarjetaTextoSuave,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Versión corregida (puedes ajustarla)',
                  style: TextStyle(
                    color: Noche.moradoFuerte,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: controller,
                  minLines: 4,
                  maxLines: 12,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFFF8F7FF),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Conservar mis notas'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Noche.moradoFuerte),
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            icon: const Icon(Icons.check),
            label: const Text(
              'Usar este texto',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      );
    },
  );
}

class _DialogoCargandoIA extends StatelessWidget {
  const _DialogoCargandoIA();

  @override
  Widget build(BuildContext context) {
    return const Dialog(
      backgroundColor: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 3, color: Noche.morado),
            ),
            SizedBox(width: 16),
            Flexible(
              child: Text(
                'La IA está redactando tus notas...',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botón pequeño "Redactar con IA" para poner junto a un campo de notas.
class BotonRedactarIA extends StatelessWidget {
  final TextEditingController controller;
  final String? Function()? titulo;
  final ValueChanged<String>? onCambio;
  final bool oscuro;

  const BotonRedactarIA({
    super.key,
    required this.controller,
    this.titulo,
    this.onCambio,
    this.oscuro = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: oscuro ? Noche.lila : Noche.moradoFuerte,
        backgroundColor: oscuro
            ? Colors.white.withOpacity(0.10)
            : const Color(0xFFEDE9FE),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      onPressed: () async {
        final resultado = await redactarConIA(
          context,
          texto: controller.text,
          titulo: titulo?.call(),
        );

        if (resultado == null) return;

        controller.text = resultado;
        controller.selection = TextSelection.collapsed(offset: resultado.length);
        onCambio?.call(resultado);
      },
      icon: const Icon(Icons.auto_awesome, size: 17),
      label: const Text(
        'Redactar con IA',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
      ),
    );
  }
}
