// VehiculoRespuesta del backend
class Vehiculo {
  final int id;
  final String matricula;
  final String marca;
  final String modelo;

  // COCHE o MOTO
  final String tipo;

  // Nombre y apellidos del propietario
  final String propietario;

  Vehiculo({
    required this.id,
    required this.matricula,
    required this.marca,
    required this.modelo,
    required this.tipo,
    required this.propietario,
  });

  bool get esCoche => tipo == 'COCHE';

  factory Vehiculo.desdeJson(Map<String, dynamic> json) {
    return Vehiculo(
      id: json['id'],
      matricula: json['matricula'],
      marca: json['marca'],
      modelo: json['modelo'],
      tipo: json['tipo'],
      propietario: json['propietario'],
    );
  }
}

// Datos que se envían al crear o modificar un vehículo (VehiculoPeticion)
class DatosVehiculo {
  final String matricula;
  final String marca;
  final String modelo;
  final String tipo;

  const DatosVehiculo({
    required this.matricula,
    required this.marca,
    required this.modelo,
    required this.tipo,
  });

  Map<String, dynamic> aJson() {
    return {
      'matricula': matricula,
      'marca': marca,
      'modelo': modelo,
      'tipo': tipo,
    };
  }
}
