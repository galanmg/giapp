import '../servicios/formato.dart';

// CambioPlazaRespuesta del backend: un cambio del histórico de plazas (RF-24)
class CambioPlaza {
  final DateTime fecha;
  final String plantaAnterior;
  final String plazaAnterior;
  final String plantaNueva;
  final String plazaNueva;

  CambioPlaza({
    required this.fecha,
    required this.plantaAnterior,
    required this.plazaAnterior,
    required this.plantaNueva,
    required this.plazaNueva,
  });

  factory CambioPlaza.desdeJson(Map<String, dynamic> json) {
    return CambioPlaza(
      fecha: leerFecha(json['fecha']),
      plantaAnterior: json['plantaAnterior'],
      plazaAnterior: json['plazaAnterior'],
      plantaNueva: json['plantaNueva'],
      plazaNueva: json['plazaNueva'],
    );
  }
}
