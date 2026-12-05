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
