class Aparcamiento {
  final int id;
  final String nombre;
  final String direccion;
  final String ciudad;
  final String gestor;

  Aparcamiento({
    required this.id,
    required this.nombre,
    required this.direccion,
    required this.ciudad,
    required this.gestor,
  });

  factory Aparcamiento.desdeJson(Map<String, dynamic> json) {
    return Aparcamiento(
      id: json['id'],
      nombre: json['nombre'],
      direccion: json['direccion'],
      ciudad: json['ciudad'],
      gestor: json['gestor'],
    );
  }
}

// Lo que se envía al dar de alta o modificar un aparcamiento
class DatosAparcamiento {
  final String nombre;
  final String direccion;
  final String ciudad;

  DatosAparcamiento({
    required this.nombre,
    required this.direccion,
    required this.ciudad,
  });

  Map<String, dynamic> aJson() {
    return {'nombre': nombre, 'direccion': direccion, 'ciudad': ciudad};
  }
}
