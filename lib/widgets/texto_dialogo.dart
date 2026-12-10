import 'package:flutter/material.dart';

/// Pide un texto en un diálogo (para editar el nombre de una submisión, etc.).
/// Regresa el texto nuevo, o null si se canceló o quedó igual/vacío.
Future<String?> pedirTexto(
  BuildContext context, {
  required String titulo,
  String inicial = '',
  String hint = '',
  int maxLength = 200,
  String boton = 'Guardar',
}) async {
  final controller = TextEditingController(text: inicial);

  final resultado = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w900)),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: maxLength,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(dialogContext, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF7C3AED)),
          onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
          child: Text(boton, style: const TextStyle(fontWeight: FontWeight.w900)),
        ),
      ],
    ),
  );

  // Se libera después de que termine la animación de cierre del diálogo.
  Future.delayed(const Duration(milliseconds: 400), controller.dispose);

  if (resultado == null || resultado.isEmpty || resultado == inicial.trim()) return null;
  return resultado;
}
