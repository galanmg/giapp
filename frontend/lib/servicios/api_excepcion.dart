// Error de la API, leído del ErrorRespuesta del backend:
// { estado, mensaje, errores: [ { campo, mensaje } ] }
class ApiExcepcion implements Exception {
  // Código HTTP. 0 si no se ha podido conectar con el servidor.
  final int estado;
  final String mensaje;
  final List<ErrorCampo> errores;

  const ApiExcepcion(this.estado, this.mensaje, [this.errores = const []]);

  bool get sinConexion => estado == 0;

  // Mensaje de validación de un campo concreto, o null si ese campo está bien.
  // Un campo puede traer varios errores: se juntan en una línea.
  String? errorDe(String campo) {
    final mensajes = errores
        .where((error) => error.campo == campo)
        .map((error) => error.mensaje)
        .toList();

    return mensajes.isEmpty ? null : mensajes.join('. ');
  }

  @override
  String toString() => mensaje;
}

class ErrorCampo {
  final String campo;
  final String mensaje;

  const ErrorCampo({required this.campo, required this.mensaje});

  factory ErrorCampo.desdeJson(Map<String, dynamic> json) {
    return ErrorCampo(
      campo: json['campo'],
      mensaje: json['mensaje'],
    );
  }
}
