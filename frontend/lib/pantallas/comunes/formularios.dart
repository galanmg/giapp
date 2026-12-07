import 'package:flutter/material.dart';

import '../../servicios/api_excepcion.dart';
import '../../servicios/formato.dart';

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

// Como @DecimalMin("0.00") y @Digits(integer = 6, fraction = 2) de los
// precios. Admite coma o punto decimal. Sin «obligatorio», vacío es válido.
String? validarPrecio(String? texto, {String? obligatorio}) {
  final precio = texto?.trim() ?? '';

  if (precio.isEmpty) return obligatorio;
  if (precio.startsWith('-')) return 'El precio no puede ser negativo';

  if (!RegExp(r'^\d{1,6}([.,]\d{1,2})?$').hasMatch(precio)) {
    return 'El precio admite como máximo 6 cifras enteras y 2 decimales';
  }

  return null;
}

// El precio de un campo ya validado con validarPrecio, para enviarlo
num leerPrecio(String texto) => num.parse(texto.trim().replaceAll(',', '.'));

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

// ---- Campo de fecha ----

// Muestra la fecha en dd/MM/yyyy y abre el calendario al pulsarlo
class CampoFecha extends StatelessWidget {
  final String etiqueta;
  final DateTime valor;
  final ValueChanged<DateTime> alCambiar;
  final String? errorServidor;
  final String? ayuda;

  // La fecha más temprana que ofrece el calendario. Si el valor actual es anterior,
  // manda el valor: el calendario no admite abrirse en una fecha que no se puede elegir.
  final DateTime? primeraFecha;

  const CampoFecha({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.alCambiar,
    this.errorServidor,
    this.ayuda,
    this.primeraFecha,
  });

  Future<void> _elegir(BuildContext context) async {
    final elegida = await showDatePicker(
      context: context,
      initialDate: valor,
      firstDate: _primeraFecha(),
      lastDate: DateTime(2035, 12, 31),
      helpText: etiqueta,
    );

    if (elegida != null) alCambiar(elegida);
  }

  DateTime _primeraFecha() {
    final primera = primeraFecha ?? DateTime(2020);
    return valor.isBefore(primera) ? valor : primera;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _elegir(context),
        borderRadius: BorderRadius.circular(4),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: etiqueta,
            helperText: ayuda,
            helperMaxLines: 2,
            border: const OutlineInputBorder(),
            suffixIcon: const Icon(Icons.calendar_today),
            errorText: errorServidor,
          ),
          child: Text(formatearFecha(valor)),
        ),
      ),
    );
  }
}
