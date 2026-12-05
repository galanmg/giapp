import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos/aparcamiento.dart';
import '../modelos/plaza.dart';
import 'api_excepcion.dart';

class ApiServicio {
  static const String urlBase = 'http://localhost:8080';

  String? _token;
  String? _nombre;
  String? _rol;

  String? get token => _token;
  String? get nombre => _nombre;
  String? get rol => _rol;

  bool get haySesion => _token != null;

  // Qué hacer cuando el servidor dice que la sesión ya no vale (401). Lo asigna
  // main.dart, que es quien sabe navegar: así este servicio no depende de las
  // pantallas.
  void Function()? alCaducarSesion;

  // ---- Autenticación ----

  // Un 401 aquí es «email o contraseña incorrectos», no una sesión caducada
  Future<void> login(String email, String password) async {
    final datos = await _post('/api/auth/login', {
      'email': email,
      'password': password,
    }, cierraSesionSi401: false);

    _token = datos['token'];
    _nombre = datos['nombre'];
    _rol = datos['rol'];
  }

  // Registro público (RF-54): siempre crea una cuenta de cliente. No inicia
  // sesión: después hay que entrar con el email y la contraseña.
  Future<void> registrar({
    required String nombre,
    required String apellidos,
    required String email,
    required String password,
    String? telefono,
  }) async {
    await _post('/api/auth/registro', {
      'nombre': nombre,
      'apellidos': apellidos,
      'email': email,
      'password': password,
      'telefono': telefono,
    }, cierraSesionSi401: false);
  }

  bool get esGestor => _rol == 'GESTOR';

  void cerrarSesion() {
    _token = null;
    _nombre = null;
    _rol = null;
    aparcamientoActual = null;
  }

  // ---- Aparcamientos (gestor) ----

  // El aparcamiento con el que trabaja el gestor. Lo usan todas las secciones
  // del gestor para pedir sus datos.
  Aparcamiento? aparcamientoActual;

  // Los aparcamientos del gestor autenticado. Si no hay ninguno elegido, o el
  // elegido ya no está en la lista, se elige el primero.
  Future<List<Aparcamiento>> obtenerAparcamientos() async {
    final List<dynamic> lista = await _get('/api/aparcamientos');
    final aparcamientos = lista
        .map((json) => Aparcamiento.desdeJson(json))
        .toList();

    final sigueEstando = aparcamientos.any(
      (aparcamiento) => aparcamiento.id == aparcamientoActual?.id,
    );

    if (!sigueEstando) {
      aparcamientoActual = aparcamientos.isEmpty ? null : aparcamientos.first;
    }

    return aparcamientos;
  }

  // ---- Plazas ----

  Future<List<Plaza>> obtenerPlazas({required int aparcamientoId}) async {
    final List<dynamic> lista = await _get(
      '/api/plazas?aparcamientoId=$aparcamientoId',
    );
    return lista.map((json) => Plaza.desdeJson(json)).toList();
  }

  // RF-15. estado: DISPONIBLE o FUERA_DE_SERVICIO. Con contratos activos no se
  // puede sacar de servicio: el backend responde 409 con el motivo.
  Future<Plaza> cambiarEstadoPlaza(int plazaId, String estado) async {
    final datos = await _patch('/api/plazas/$plazaId/estado', {
      'estado': estado,
    });
    return Plaza.desdeJson(datos);
  }

  // ---- Peticiones genéricas ----

  Future<dynamic> _get(String ruta) => _enviar('GET', ruta);

  Future<dynamic> _post(
    String ruta,
    Object? cuerpo, {
    bool cierraSesionSi401 = true,
  }) => _enviar(
    'POST',
    ruta,
    cuerpo: cuerpo,
    cierraSesionSi401: cierraSesionSi401,
  );

  // put y delete aún no los usa ninguna pantalla: los usarán las de las tareas
  // siguientes. Cuando se usen, sobra su «ignore».

  // ignore: unused_element
  Future<dynamic> _put(String ruta, Object? cuerpo) =>
      _enviar('PUT', ruta, cuerpo: cuerpo);

  Future<dynamic> _patch(String ruta, [Object? cuerpo]) =>
      _enviar('PATCH', ruta, cuerpo: cuerpo);

  // ignore: unused_element
  Future<dynamic> _delete(String ruta) => _enviar('DELETE', ruta);

  // Devuelve el JSON ya decodificado (null si la respuesta no trae cuerpo, como
  // un 204). Si la respuesta no es 2xx, lanza una ApiExcepcion.
  Future<dynamic> _enviar(
    String metodo,
    String ruta, {
    Object? cuerpo,
    bool cierraSesionSi401 = true,
  }) async {
    final peticion = http.Request(metodo, Uri.parse('$urlBase$ruta'));

    if (_token != null) {
      peticion.headers['Authorization'] = 'Bearer $_token';
    }

    if (cuerpo != null) {
      peticion.headers['Content-Type'] = 'application/json; charset=utf-8';
      peticion.body = jsonEncode(cuerpo);
    }

    final http.Response respuesta;

    try {
      respuesta = await http.Response.fromStream(await peticion.send());
    } on http.ClientException {
      throw const ApiExcepcion(
        0,
        'No se puede conectar con el servidor. Comprueba que la API está arrancada',
      );
    }

    // Siempre desde los bytes: respuesta.body estropearía las tildes
    final texto = utf8.decode(respuesta.bodyBytes);

    if (respuesta.statusCode >= 200 && respuesta.statusCode < 300) {
      return texto.isEmpty ? null : jsonDecode(texto);
    }

    final error = _leerError(respuesta.statusCode, texto);

    if (respuesta.statusCode == 401 && cierraSesionSi401) {
      cerrarSesion();
      alCaducarSesion?.call();
    }

    throw error;
  }

  ApiExcepcion _leerError(int estado, String texto) {
    final datos = _comoObjetoJson(texto);

    if (datos == null) {
      return ApiExcepcion(estado, _mensajePorDefecto(estado));
    }

    final errores = (datos['errores'] as List<dynamic>? ?? [])
        .map((error) => ErrorCampo.desdeJson(error))
        .toList();

    return ApiExcepcion(
      estado,
      datos['mensaje'] ?? _mensajePorDefecto(estado),
      errores,
    );
  }

  // El cuerpo de un error puede no ser JSON (por ejemplo, un proxy que falla)
  Map<String, dynamic>? _comoObjetoJson(String texto) {
    try {
      final datos = jsonDecode(texto);
      return datos is Map<String, dynamic> ? datos : null;
    } on FormatException {
      return null;
    }
  }

  String _mensajePorDefecto(int estado) {
    return switch (estado) {
      401 => 'Hace falta iniciar sesión',
      403 => 'No tienes permiso para hacer esto',
      404 => 'No se ha encontrado lo que buscabas',
      _ => 'Ha ocurrido un error inesperado en el servidor ($estado)',
    };
  }
}

// Una unica instancia para toda la aplicacion
final ApiServicio api = ApiServicio();
