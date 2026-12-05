import 'package:flutter/material.dart';

// Colores y textos de los estados que llegan de la API como enumerados

// Situación de una plaza (RF-16)
Color colorSituacion(String situacion) {
  return switch (situacion) {
    'LIBRE' => Colors.green.shade700,
    'PARCIAL' => Colors.amber.shade800,
    'COMPLETA' => Colors.red.shade700,
    _ => Colors.grey.shade600,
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

// Estado de un contrato
Color colorEstadoContrato(String estado) {
  return switch (estado) {
    'ACTIVO' => Colors.green.shade700,
    'RESCINDIDO' => Colors.red.shade700,
    _ => Colors.grey.shade600,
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
    'PAGADO' => Colors.green.shade700,
    'PENDIENTE' => Colors.amber.shade800,
    'IMPAGADO' => Colors.red.shade700,
    _ => Colors.grey.shade600,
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

// Etiqueta de color con el texto de un estado
class EtiquetaEstado extends StatelessWidget {
  final String texto;
  final Color color;

  const EtiquetaEstado({super.key, required this.texto, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        texto,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
