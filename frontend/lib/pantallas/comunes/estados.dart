import 'package:flutter/material.dart';

import '../../tema.dart';

// Colores y textos de los estados que llegan de la API como enumerados. Los
// colores son los de los wireframes: verde si está bien, ámbar si está a
// medias o pendiente, rojo si hay un problema, azul si está en vigor y gris si
// ya no cuenta.

// Situación de una plaza (RF-16)
Color colorSituacion(String situacion) {
  return switch (situacion) {
    'LIBRE' => ColoresGiapp.ok,
    'PARCIAL' => ColoresGiapp.aviso,
    'COMPLETA' => ColoresGiapp.mal,
    _ => ColoresGiapp.gris,
  };
}

String textoSituacion(String situacion) {
  return switch (situacion) {
    'LIBRE' => 'Libre',
    'PARCIAL' => 'Parcial',
    'COMPLETA' => 'Completa',
    'FUERA_DE_SERVICIO' => 'Fuera de servicio',
    _ => situacion,
  };
}

// Estado de un contrato. Activo va en azul, como en los wireframes: el verde
// queda para lo que está pagado o libre.
Color colorEstadoContrato(String estado) {
  return switch (estado) {
    'ACTIVO' => ColoresGiapp.azulHondo,
    'RESCINDIDO' => ColoresGiapp.mal,
    _ => ColoresGiapp.gris,
  };
}

String textoEstadoContrato(String estado) {
  return switch (estado) {
    'ACTIVO' => 'Activo',
    'FINALIZADO' => 'Finalizado',
    'RESCINDIDO' => 'Rescindido',
    _ => estado,
  };
}

// Periodicidad de pago de un contrato
const periodicidades = ['MENSUAL', 'TRIMESTRAL', 'SEMESTRAL', 'ANUAL'];

String textoPeriodicidad(String periodicidad) {
  return switch (periodicidad) {
    'MENSUAL' => 'Mensual',
    'TRIMESTRAL' => 'Trimestral',
    'SEMESTRAL' => 'Semestral',
    'ANUAL' => 'Anual',
    _ => periodicidad,
  };
}

// Estado de un recibo
Color colorEstadoRecibo(String estado) {
  return switch (estado) {
    'PAGADO' => ColoresGiapp.ok,
    'PENDIENTE' => ColoresGiapp.aviso,
    'IMPAGADO' => ColoresGiapp.mal,
    _ => ColoresGiapp.gris,
  };
}

String textoEstadoRecibo(String estado) {
  return switch (estado) {
    'PAGADO' => 'Pagado',
    'PENDIENTE' => 'Pendiente',
    'IMPAGADO' => 'Impagado',
    _ => estado,
  };
}

// Forma de pago de un recibo (RF-32)
String textoFormaPago(String formaPago) {
  return switch (formaPago) {
    'EFECTIVO' => 'Efectivo',
    'TRANSFERENCIA_BIZUM' => 'Transferencia / Bizum',
    _ => formaPago,
  };
}

// El fondo claro que acompaña a cada color de estado en los wireframes
Color fondoDeEstado(Color color) {
  return switch (color) {
    ColoresGiapp.ok => ColoresGiapp.okFondo,
    ColoresGiapp.aviso => ColoresGiapp.avisoFondo,
    ColoresGiapp.mal => ColoresGiapp.malFondo,
    ColoresGiapp.azulHondo => ColoresGiapp.azulSuave,
    _ => color.withValues(alpha: 0.12),
  };
}

// Etiqueta con el texto de un estado sobre su fondo de color
class EtiquetaEstado extends StatelessWidget {
  final String texto;
  final Color color;

  const EtiquetaEstado({super.key, required this.texto, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: fondoDeEstado(color),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
