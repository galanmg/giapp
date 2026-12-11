// UsuarioRespuesta del backend
class Usuario {
  final int id;
  final String nombre;
  final String apellidos;
  final String email;
  final String? telefono;
  final String rol;
  final bool activo;

  Usuario({
    required this.id,
    required this.nombre,
    required this.apellidos,
    required this.email,
    required this.telefono,
    required this.rol,
    required this.activo,
  });

  String get nombreCompleto => '$nombre $apellidos';

  factory Usuario.desdeJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'],
      nombre: json['nombre'],
      apellidos: json['apellidos'],
      email: json['email'],
      telefono: json['telefono'],
      rol: json['rol'],
      activo: json['activo'],
    );
  }
}

// Resultado de buscar a un usuario por su email exacto (RF-55): solo lo necesario
// para confirmar que es la persona antes de vincularla
class ClienteEncontrado {
  final int id;
  final String nombre;
  final String apellidos;

  ClienteEncontrado({
    required this.id,
    required this.nombre,
    required this.apellidos,
  });

  String get nombreCompleto => '$nombre $apellidos';

  factory ClienteEncontrado.desdeJson(Map<String, dynamic> json) {
    return ClienteEncontrado(
      id: json['id'],
      nombre: json['nombre'],
      apellidos: json['apellidos'],
    );
  }
}
