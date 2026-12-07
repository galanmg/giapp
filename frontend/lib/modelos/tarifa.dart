import '../servicios/formato.dart';

class Tarifa {
  final int id;

  // COCHE o MOTO
  final String tipoVehiculo;
  final num precioMensual;
  final DateTime vigenteDesde;

  Tarifa({
    required this.id,
    required this.tipoVehiculo,
    required this.precioMensual,
    required this.vigenteDesde,
  });

  factory Tarifa.desdeJson(Map<String, dynamic> json) {
    return Tarifa(
      id: json['id'],
      tipoVehiculo: json['tipoVehiculo'],
      precioMensual: json['precioMensual'],
      vigenteDesde: leerFecha(json['vigenteDesde']),
    );
  }
}
