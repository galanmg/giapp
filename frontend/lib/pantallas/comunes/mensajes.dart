import 'package:flutter/material.dart';

import '../../servicios/api_excepcion.dart';

// Texto para el usuario a partir de cualquier error que llegue a una pantalla
String mensajeDeError(Object? error) {
  if (error is ApiExcepcion) {
    return error.mensaje;
  }

  return 'Ha ocurrido un error inesperado';
}

// Los SnackBar se ponen en cola: sin retirar el actual, un mensaje nuevo
// esperaría detrás de los anteriores (4 segundos cada uno) y un error podría
// verse mucho después de la acción que lo causó. Cada mensaje sustituye al
// que se esté mostrando.
void _mostrar(BuildContext context, SnackBar snackBar) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(snackBar);
}

// SnackBar con el resultado de una acción que ha ido bien
void mostrarAviso(BuildContext context, String texto) {
  _mostrar(context, SnackBar(content: Text(texto)));
}

// SnackBar rojo con el mensaje del error. Para errores de una acción
// (guardar, borrar...) que no impiden seguir usando la pantalla.
void mostrarError(BuildContext context, Object error) {
  _mostrar(
    context,
    SnackBar(
      content: Text(mensajeDeError(error)),
      backgroundColor: Theme.of(context).colorScheme.error,
    ),
  );
}
