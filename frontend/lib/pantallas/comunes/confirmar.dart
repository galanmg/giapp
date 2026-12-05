import 'package:flutter/material.dart';

// Pregunta de confirmación antes de una acción. Devuelve true solo si se pulsa
// el botón de confirmar (cerrar el diálogo de otra forma cuenta como no).
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String texto,
  String textoConfirmar = 'Confirmar',
}) async {
  final respuesta = await showDialog<bool>(
    context: context,
    builder: (contexto) => AlertDialog(
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(contexto).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(contexto).pop(true),
          child: Text(textoConfirmar),
        ),
      ],
    ),
  );

  return respuesta == true;
}
