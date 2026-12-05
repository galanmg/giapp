import '../servicios/formato.dart';

// ContratoRespuesta del backend
class Contrato {
  final int id;
  final DateTime fechaInicio;
  final DateTime? fechaFin;

  // MENSUAL, TRIMESTRAL, SEMESTRAL o ANUAL
  final String periodicidad;
  final num precioMensual;

  // ACTIVO, FINALIZADO o RESCINDIDO
  final String estado;

  // Nombre y apellidos del titular
  final String titular;
  final String aparcamiento;
  final String planta;
  final String plaza;

  // Matrícula
  final String vehiculo;

  // Medias plazas que ocupa: 2 un coche, 1 una moto
  final int ocupacion;

  Contrato({
    required this.id,
    required this.fechaInicio,
    required this.fechaFin,
    required this.periodicidad,
    required this.precioMensual,
    required this.estado,
    required this.titular,
    required this.aparcamiento,
    required this.planta,
    required this.plaza,
    required this.vehiculo,
    required this.ocupacion,
  });

  bool get activo => estado == 'ACTIVO';

  factory Contrato.desdeJson(Map<String, dynamic> json) {
    return Contrato(
      id: json['id'],
      fechaInicio: leerFecha(json['fechaInicio']),
      fechaFin: leerFechaOpcional(json['fechaFin']),
      periodicidad: json['periodicidad'],
      precioMensual: json['precioMensual'],
      estado: json['estado'],
      titular: json['titular'],
      aparcamiento: json['aparcamiento'],
      planta: json['planta'],
      plaza: json['plaza'],
      vehiculo: json['vehiculo'],
      ocupacion: json['ocupacion'],
    );
  }
}

// Datos para crear un contrato (ContratoPeticion). precioMensual y
// codigoPromocion son opcionales: sin precio se aplica la tarifa vigente.
class DatosContrato {
  final DateTime fechaInicio;
  final String periodicidad;
  final num? precioMensual;
  final int titularId;
  final int plazaId;
  final int vehiculoId;
  final String? codigoPromocion;

  const DatosContrato({
    required this.fechaInicio,
    required this.periodicidad,
    required this.precioMensual,
    required this.titularId,
    required this.plazaId,
    required this.vehiculoId,
    required this.codigoPromocion,
  });

  Map<String, dynamic> aJson() {
    return {
      'fechaInicio': fechaParaApi(fechaInicio),
      'periodicidad': periodicidad,
      'precioMensual': precioMensual,
      'titularId': titularId,
      'plazaId': plazaId,
      'vehiculoId': vehiculoId,
      'codigoPromocion': codigoPromocion,
    };
  }
}
