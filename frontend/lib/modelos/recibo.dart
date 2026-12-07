import '../servicios/formato.dart';

// ReciboRespuesta del backend
class Recibo {
  final int id;
  final int contratoId;
  final String aparcamiento;
  final String plaza;

  // Nombre y apellidos del titular del contrato
  final String titular;
  final DateTime periodoInicio;
  final DateTime periodoFin;
  final int numeroMeses;
  final num importeTotal;
  final DateTime fechaEmision;
  final DateTime fechaVencimiento;
  final DateTime? fechaPago;

  // EFECTIVO o TRANSFERENCIA_BIZUM; null si no está pagado
  final String? formaPago;

  // PENDIENTE, PAGADO o IMPAGADO
  final String estado;

  Recibo({
    required this.id,
    required this.contratoId,
    required this.aparcamiento,
    required this.plaza,
    required this.titular,
    required this.periodoInicio,
    required this.periodoFin,
    required this.numeroMeses,
    required this.importeTotal,
    required this.fechaEmision,
    required this.fechaVencimiento,
    required this.fechaPago,
    required this.formaPago,
    required this.estado,
  });

  // Se puede registrar el pago de un recibo pendiente o impagado (RF-32)
  bool get sePuedePagar => estado == 'PENDIENTE' || estado == 'IMPAGADO';

  factory Recibo.desdeJson(Map<String, dynamic> json) {
    return Recibo(
      id: json['id'],
      contratoId: json['contratoId'],
      aparcamiento: json['aparcamiento'],
      plaza: json['plaza'],
      titular: json['titular'],
      periodoInicio: leerFecha(json['periodoInicio']),
      periodoFin: leerFecha(json['periodoFin']),
      numeroMeses: json['numeroMeses'],
      importeTotal: json['importeTotal'],
      fechaEmision: leerFecha(json['fechaEmision']),
      fechaVencimiento: leerFecha(json['fechaVencimiento']),
      fechaPago: leerFechaOpcional(json['fechaPago']),
      formaPago: json['formaPago'],
      estado: json['estado'],
    );
  }
}

// IngresosRespuesta: lo cobrado entre dos fechas de pago (RF-35)
class Ingresos {
  final DateTime desde;
  final DateTime hasta;
  final num total;
  final int numeroRecibos;

  Ingresos({
    required this.desde,
    required this.hasta,
    required this.total,
    required this.numeroRecibos,
  });

  factory Ingresos.desdeJson(Map<String, dynamic> json) {
    return Ingresos(
      desde: leerFecha(json['desde']),
      hasta: leerFecha(json['hasta']),
      total: json['total'],
      numeroRecibos: json['numeroRecibos'],
    );
  }
}

// GeneracionRespuesta: resultado de lanzar a mano el proceso diario
class Generacion {
  final int recibosMarcadosImpagados;
  final int recibosCreados;

  Generacion({
    required this.recibosMarcadosImpagados,
    required this.recibosCreados,
  });

  factory Generacion.desdeJson(Map<String, dynamic> json) {
    return Generacion(
      recibosMarcadosImpagados: json['recibosMarcadosImpagados'],
      recibosCreados: json['recibosCreados'],
    );
  }
}
