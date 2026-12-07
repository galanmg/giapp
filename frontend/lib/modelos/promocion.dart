import '../servicios/formato.dart';

class Promocion {
  final int id;
  final String codigo;
  final int porcentajeDescuento;
  final DateTime fechaCaducidad;
  final bool activa;

  Promocion({
    required this.id,
    required this.codigo,
    required this.porcentajeDescuento,
    required this.fechaCaducidad,
    required this.activa,
  });

  // Caducada si la fecha de caducidad ya ha pasado: el día de caducidad
  // todavía vale, como en el backend
  bool get caducada {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    return fechaCaducidad.isBefore(hoy);
  }

  factory Promocion.desdeJson(Map<String, dynamic> json) {
    return Promocion(
      id: json['id'],
      codigo: json['codigo'],
      porcentajeDescuento: json['porcentajeDescuento'],
      fechaCaducidad: leerFecha(json['fechaCaducidad']),
      activa: json['activa'],
    );
  }
}

// Lo que se envía al dar de alta o modificar una promoción
class DatosPromocion {
  final int aparcamientoId;
  final String codigo;
  final int porcentajeDescuento;
  final DateTime fechaCaducidad;

  DatosPromocion({
    required this.aparcamientoId,
    required this.codigo,
    required this.porcentajeDescuento,
    required this.fechaCaducidad,
  });

  Map<String, dynamic> aJson() {
    return {
      'aparcamientoId': aparcamientoId,
      'codigo': codigo,
      'porcentajeDescuento': porcentajeDescuento,
      'fechaCaducidad': fechaParaApi(fechaCaducidad),
    };
  }
}
