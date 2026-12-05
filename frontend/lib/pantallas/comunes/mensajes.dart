import 'package:flutter/material.dart';

import '../../servicios/api_excepcion.dart';

// Texto para el usuario a partir de cualquier error que llegue a una pantalla
String mensajeDeError(Object? error) {
  if (error is ApiExcepcion) {
    return error.mensaje;
  }

  return 'Ha ocurrido un error inesperado';
}

// SnackBar rojo con el mensaje del error. Para errores de una acción
// (guardar, borrar...) que no impiden seguir usando la pantalla.
void mostrarError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(mensajeDeError(error)),
      backgroundColor: Theme.of(context).colorScheme.error,
    ),
  );
}
