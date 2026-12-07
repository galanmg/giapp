import 'package:flutter/material.dart';

import '../../servicios/api_excepcion.dart';

// Piezas comunes de los formularios: validadores con las mismas reglas que
// los DTO del backend, y un campo de texto que muestra el error del servidor.

// ---- Validadores ----

// Como @NotBlank: un texto de solo espacios cuenta como vacío
String? validarObligatorio(String? texto, String mensaje) {
  return texto == null || texto.trim().isEmpty ? mensaje : null;
}

// Tan permisivo como el @Email del backend: algo a cada lado de una @ y sin
// espacios. Si fuera más estricto, rechazaría emails que el servidor acepta.
String? validarEmail(String? texto) {
  final email = texto?.trim() ?? '';

  if (email.isEmpty) return 'El email es obligatorio';

  if (!RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(email)) {
    return 'El email no tiene un formato válido';
  }

  return null;
}

// @NotBlank y @Size(min = 8)
String? validarPassword(String? texto) {
  final obligatoria = validarObligatorio(texto, 'La contraseña es obligatoria');
  if (obligatoria != null) return obligatoria;

  if (texto!.length < 8) {
    return 'La contraseña debe tener al menos 8 caracteres';
  }

  return null;
}

// Como @NotNull con @Min y @Max: un número entero, con signo si min lo permite
String? validarEntero(
  String? texto, {
  required String obligatorio,
  int? min,
  int? max,
  String? mensajeMin,
  String? mensajeMax,
}) {
  final numero = int.tryParse(texto?.trim() ?? '');

  if ((texto?.trim() ?? '').isEmpty) return obligatorio;
  if (numero == null) return 'Tiene que ser un número entero';
  if (min != null && numero < min) return mensajeMin ?? 'El mínimo es $min';
  if (max != null && numero > max) return mensajeMax ?? 'El máximo es $max';

  return null;
}

// Errores por campo de un 400 del servidor, para mostrarlos en cada campo
Map<String, String> erroresPorCampo(ApiExcepcion error) {
  return {
    for (final errorCampo in error.errores)
      errorCampo.campo: error.errorDe(errorCampo.campo)!,
  };
}

// ---- Campo de texto ----

// Campo de formulario con su validador y, si lo hay, el error que devolvió el
// servidor, que manda sobre el del validador. alCambiar sirve para borrar ese
// error en cuanto el usuario edita el campo.
class CampoTexto extends StatelessWidget {
  final TextEditingController controlador;
  final String etiqueta;
  final int? longitudMaxima;
  final TextInputType? teclado;
  final bool oculto;
  final FormFieldValidator<String>? validar;
  final String? errorServidor;

  // Texto de ayuda bajo el campo
  final String? ayuda;
  final VoidCallback? alCambiar;
  final VoidCallback? alEnviar;

  const CampoTexto({
    super.key,
    required this.controlador,
    required this.etiqueta,
    this.longitudMaxima,
    this.teclado,
    this.oculto = false,
    this.validar,
    this.errorServidor,
    this.ayuda,
    this.alCambiar,
    this.alEnviar,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controlador,
        decoration: InputDecoration(
          labelText: etiqueta,
          helperText: ayuda,
          helperMaxLines: 2,
          border: const OutlineInputBorder(),
          // Sin el contador «0/100» debajo del campo
          counterText: '',
        ),
        maxLength: longitudMaxima,
        keyboardType: teclado,
        obscureText: oculto,
        validator: validar,
        forceErrorText: errorServidor,
        onChanged: alCambiar == null ? null : (_) => alCambiar!(),
        onFieldSubmitted: alEnviar == null ? null : (_) => alEnviar!(),
      ),
    );
  }
}
