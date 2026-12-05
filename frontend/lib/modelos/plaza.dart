class Plaza {
  final int id;
  final String numero;
  final int capacidad;
  final bool admiteCoche;
  final String estado;
  final String planta;
  final int mediasOcupadas;

  // Calculada en el backend: LIBRE, PARCIAL, COMPLETA o FUERA_DE_SERVICIO
  final String situacion;

  Plaza({
    required this.id,
    required this.numero,
    required this.capacidad,
    required this.admiteCoche,
    required this.estado,
    required this.planta,
    required this.mediasOcupadas,
    required this.situacion,
  });

  bool get disponible => estado == 'DISPONIBLE';

  factory Plaza.desdeJson(Map<String, dynamic> json) {
    return Plaza(
      id: json['id'],
      numero: json['numero'],
      capacidad: json['capacidad'],
      admiteCoche: json['admiteCoche'],
      estado: json['estado'],
      planta: json['planta'],
      mediasOcupadas: json['mediasOcupadas'],
      situacion: json['situacion'],
    );
  }
}
