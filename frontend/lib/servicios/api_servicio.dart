import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../modelos/aparcamiento.dart';
import '../modelos/cambio_plaza.dart';
import '../modelos/contrato.dart';
import '../modelos/planta.dart';
import '../modelos/plaza.dart';
import '../modelos/promocion.dart';
import '../modelos/recibo.dart';
import '../modelos/tarifa.dart';
import '../modelos/usuario.dart';
import '../modelos/vehiculo.dart';
import 'api_excepcion.dart';
import 'formato.dart';

class ApiServicio {
  // Dirección de la API. Se puede fijar al compilar con
  // --dart-define=API_URL=http://...; si no, se elige según la plataforma: el
  // emulador de Android ve el ordenador como 10.0.2.2, y la web y el
  // escritorio, como localhost.
  static const String _urlCompilada = String.fromEnvironment('API_URL');

  static final String urlBase = _urlCompilada.isNotEmpty
      ? _urlCompilada
      : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? 'http://10.0.2.2:8080'
      : 'http://localhost:8080';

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
  // elegido ya no está en la lista, se elige el primero. Si sigue estando, se
  // sustituye por el recién leído, por si se han cambiado sus datos.
  Future<List<Aparcamiento>> obtenerAparcamientos() async {
    final List<dynamic> lista = await _get('/api/aparcamientos');
    final aparcamientos = lista
        .map((json) => Aparcamiento.desdeJson(json))
        .toList();

    final elegido = aparcamientos
        .where((aparcamiento) => aparcamiento.id == aparcamientoActual?.id)
        .firstOrNull;

    aparcamientoActual =
        elegido ?? (aparcamientos.isEmpty ? null : aparcamientos.first);

    return aparcamientos;
  }

  // RF-10
  Future<Aparcamiento> crearAparcamiento(DatosAparcamiento datos) async {
    final json = await _post('/api/aparcamientos', datos.aJson());
    return Aparcamiento.desdeJson(json);
  }

  // RF-11
  Future<Aparcamiento> actualizarAparcamiento(
    int aparcamientoId,
    DatosAparcamiento datos,
  ) async {
    final json = await _put(
      '/api/aparcamientos/$aparcamientoId',
      datos.aJson(),
    );
    return Aparcamiento.desdeJson(json);
  }

  // RF-11. Si todavía tiene plantas, clientes, tarifas o promociones, la base
  // de datos no deja borrarlo y el backend responde 409.
  Future<void> eliminarAparcamiento(int aparcamientoId) async {
    await _delete('/api/aparcamientos/$aparcamientoId');
  }

  // ---- Plantas (gestor) ----

  // Ordenadas por nivel
  Future<List<Planta>> obtenerPlantas({required int aparcamientoId}) async {
    final List<dynamic> lista = await _get(
      '/api/plantas?aparcamientoId=$aparcamientoId',
    );
    return lista.map((json) => Planta.desdeJson(json)).toList();
  }

  // RF-12. El identificador es único dentro del aparcamiento (409 si se repite).
  Future<Planta> crearPlanta({
    required int aparcamientoId,
    required String identificador,
    required int nivel,
  }) async {
    final json = await _post('/api/plantas', {
      'identificador': identificador,
      'nivel': nivel,
      'aparcamientoId': aparcamientoId,
    });
    return Planta.desdeJson(json);
  }

  Future<Planta> actualizarPlanta(
    int plantaId, {
    required int aparcamientoId,
    required String identificador,
    required int nivel,
  }) async {
    final json = await _put('/api/plantas/$plantaId', {
      'identificador': identificador,
      'nivel': nivel,
      'aparcamientoId': aparcamientoId,
    });
    return Planta.desdeJson(json);
  }

  // Con plazas no se puede borrar: 409
  Future<void> eliminarPlanta(int plantaId) async {
    await _delete('/api/plantas/$plantaId');
  }

  // ---- Tarifas (gestor) ----

  // RF-17. Ordenadas por tipo de vehículo y, dentro de cada tipo, de la más
  // reciente a la más antigua. Las tarifas no se modifican: un cambio de
  // precio es una tarifa nueva con su fecha de entrada en vigor.
  Future<List<Tarifa>> obtenerTarifas({required int aparcamientoId}) async {
    final List<dynamic> lista = await _get(
      '/api/tarifas?aparcamientoId=$aparcamientoId',
    );
    return lista.map((json) => Tarifa.desdeJson(json)).toList();
  }

  // 409 si ya hay una para ese tipo de vehículo con la misma fecha
  Future<Tarifa> crearTarifa({
    required int aparcamientoId,
    required String tipoVehiculo,
    required num precioMensual,
    required DateTime vigenteDesde,
  }) async {
    final json = await _post('/api/tarifas', {
      'aparcamientoId': aparcamientoId,
      'tipoVehiculo': tipoVehiculo,
      'precioMensual': precioMensual,
      'vigenteDesde': fechaParaApi(vigenteDesde),
    });
    return Tarifa.desdeJson(json);
  }

  // ---- Promociones (gestor) ----

  // RF-18. Ordenadas por código.
  Future<List<Promocion>> obtenerPromociones({
    required int aparcamientoId,
  }) async {
    final List<dynamic> lista = await _get(
      '/api/promociones?aparcamientoId=$aparcamientoId',
    );
    return lista.map((json) => Promocion.desdeJson(json)).toList();
  }

  // El backend guarda el código en mayúsculas; 409 si se repite en el
  // aparcamiento
  Future<Promocion> crearPromocion(DatosPromocion datos) async {
    final json = await _post('/api/promociones', datos.aJson());
    return Promocion.desdeJson(json);
  }

  Future<Promocion> actualizarPromocion(
    int promocionId,
    DatosPromocion datos,
  ) async {
    final json = await _put('/api/promociones/$promocionId', datos.aJson());
    return Promocion.desdeJson(json);
  }

  // RF-19: activar o desactivar sin eliminarla
  Future<Promocion> cambiarActivaPromocion(int promocionId, bool activa) async {
    final json = await _patch(
      '/api/promociones/$promocionId/${activa ? 'activar' : 'desactivar'}',
    );
    return Promocion.desdeJson(json);
  }

  // El contrato guarda el precio con el descuento ya aplicado, sin enlace a
  // la promoción: borrarla no cambia los contratos que la usaron
  Future<void> eliminarPromocion(int promocionId) async {
    await _delete('/api/promociones/$promocionId');
  }

  // ---- Plazas ----

  Future<List<Plaza>> obtenerPlazas({required int aparcamientoId}) async {
    final List<dynamic> lista = await _get(
      '/api/plazas?aparcamientoId=$aparcamientoId',
    );
    return lista.map((json) => Plaza.desdeJson(json)).toList();
  }

  // RF-13
  Future<Plaza> crearPlaza(DatosPlaza datos) async {
    final json = await _post('/api/plazas', datos.aJson());
    return Plaza.desdeJson(json);
  }

  // No se puede dejar fuera a los contratos activos que ya tiene: si la nueva
  // capacidad no les basta, o se le quita admitir coches teniendo uno, 409.
  Future<Plaza> actualizarPlaza(int plazaId, DatosPlaza datos) async {
    final json = await _put('/api/plazas/$plazaId', datos.aJson());
    return Plaza.desdeJson(json);
  }

  // RF-14. Todo o nada: si algún número ya existe en la planta, no se crea
  // ninguna y el 409 dice cuáles chocan. Como mucho 100 por lote.
  Future<List<Plaza>> crearPlazasEnLote({
    required int plantaId,
    required String prefijo,
    required int numeroInicial,
    required int numeroFinal,
    required int capacidad,
    required bool admiteCoche,
  }) async {
    final List<dynamic> lista = await _post('/api/plazas/lote', {
      'plantaId': plantaId,
      'prefijo': prefijo,
      'numeroInicial': numeroInicial,
      'numeroFinal': numeroFinal,
      'capacidad': capacidad,
      'admiteCoche': admiteCoche,
    });
    return lista.map((json) => Plaza.desdeJson(json)).toList();
  }

  // Una plaza que ha tenido contratos no se borra (409): se pone fuera de servicio
  Future<void> eliminarPlaza(int plazaId) async {
    await _delete('/api/plazas/$plazaId');
  }

  // RF-15. estado: DISPONIBLE o FUERA_DE_SERVICIO. Con contratos activos no se
  // puede sacar de servicio: el backend responde 409 con el motivo.
  Future<Plaza> cambiarEstadoPlaza(int plazaId, String estado) async {
    final datos = await _patch('/api/plazas/$plazaId/estado', {
      'estado': estado,
    });
    return Plaza.desdeJson(datos);
  }

  // ---- Clientes de un aparcamiento (gestor) ----

  // RF-06: los clientes activos del aparcamiento; texto filtra por nombre,
  // apellidos o email
  Future<List<Usuario>> obtenerClientes({
    required int aparcamientoId,
    String texto = '',
  }) async {
    final parametros = {
      'aparcamientoId': '$aparcamientoId',
      if (texto.trim().isNotEmpty) 'texto': texto.trim(),
    };

    final List<dynamic> lista = await _get(
      '/api/clientes?${Uri(queryParameters: parametros).query}',
    );
    return lista.map((json) => Usuario.desdeJson(json)).toList();
  }

  // RF-55: cualquier cliente registrado, solo por su email exacto. 404 si no hay.
  Future<ClienteEncontrado> buscarClientePorEmail(String email) async {
    final consulta = Uri(queryParameters: {'email': email.trim()}).query;
    return ClienteEncontrado.desdeJson(
      await _get('/api/clientes/buscar?$consulta'),
    );
  }

  // RF-01: crea la cuenta y la vincula al aparcamiento. 409 si el email existe.
  Future<Usuario> altaCliente({
    required String nombre,
    required String apellidos,
    required String email,
    required String password,
    String? telefono,
    required int aparcamientoId,
  }) async {
    final datos = await _post('/api/clientes', {
      'nombre': nombre,
      'apellidos': apellidos,
      'email': email,
      'password': password,
      'telefono': telefono,
      'aparcamientoId': aparcamientoId,
    });
    return Usuario.desdeJson(datos);
  }

  // RF-55. 409 si ya está dado de alta en ese aparcamiento.
  Future<void> vincularCliente({
    required int aparcamientoId,
    required int clienteId,
  }) async {
    await _post('/api/aparcamientos/$aparcamientoId/clientes', {
      'clienteId': clienteId,
    });
  }

  // RF-06. 409 si tiene contratos activos en ese aparcamiento.
  Future<void> darDeBajaCliente({
    required int aparcamientoId,
    required int clienteId,
  }) async {
    await _patch('/api/aparcamientos/$aparcamientoId/clientes/$clienteId/baja');
  }

  // ---- Vehículos de un cliente (gestor, RF-07 y RF-08) ----

  Future<List<Vehiculo>> obtenerVehiculosDeCliente(int clienteId) async {
    final List<dynamic> lista = await _get(
      '/api/clientes/$clienteId/vehiculos',
    );
    return lista.map((json) => Vehiculo.desdeJson(json)).toList();
  }

  Future<Vehiculo> crearVehiculoDeCliente(
    int clienteId,
    DatosVehiculo datos,
  ) async {
    return Vehiculo.desdeJson(
      await _post('/api/clientes/$clienteId/vehiculos', datos.aJson()),
    );
  }

  // 409 si se cambia el tipo de un vehículo con contrato activo
  Future<Vehiculo> actualizarVehiculo(
    int vehiculoId,
    DatosVehiculo datos,
  ) async {
    return Vehiculo.desdeJson(
      await _put('/api/vehiculos/$vehiculoId', datos.aJson()),
    );
  }

  // 409 si tiene un contrato activo
  Future<void> eliminarVehiculo(int vehiculoId) async {
    await _delete('/api/vehiculos/$vehiculoId');
  }

  // ---- Contratos (gestor) ----

  // RF-26. estado: ACTIVO, FINALIZADO o RESCINDIDO; null para todos.
  // clienteId: null para todos los clientes.
  Future<List<Contrato>> obtenerContratos({
    required int aparcamientoId,
    String? estado,
    int? clienteId,
  }) async {
    final parametros = {
      'aparcamientoId': '$aparcamientoId',
      // «?» delante del valor: la clave solo se añade si no es null
      'estado': ?estado,
      'clienteId': ?clienteId?.toString(),
    };

    final List<dynamic> lista = await _get(
      '/api/contratos?${Uri(queryParameters: parametros).query}',
    );
    return lista.map((json) => Contrato.desdeJson(json)).toList();
  }

  // RF-20 a RF-23. El backend comprueba la capacidad con Plaza.admite() (409
  // si no cabe), aplica la tarifa vigente si no hay precio y la promoción si
  // hay código (400 si no vale), y emite el primer recibo.
  Future<Contrato> crearContrato(DatosContrato datos) async {
    return Contrato.desdeJson(await _post('/api/contratos', datos.aJson()));
  }

  // RF-25. estado: FINALIZADO o RESCINDIDO.
  Future<Contrato> finalizarContrato(
    int contratoId, {
    required DateTime fechaFin,
    required String estado,
  }) async {
    return Contrato.desdeJson(
      await _patch('/api/contratos/$contratoId/finalizar', {
        'fechaFin': fechaParaApi(fechaFin),
        'estado': estado,
      }),
    );
  }

  // RF-24. 409 si el vehículo no cabe en la plaza nueva.
  Future<Contrato> cambiarPlazaContrato(int contratoId, int plazaId) async {
    return Contrato.desdeJson(
      await _patch('/api/contratos/$contratoId/plaza', {'plazaId': plazaId}),
    );
  }

  // RF-24. Histórico de plazas de un contrato, del cambio más antiguo al último
  Future<List<CambioPlaza>> obtenerCambiosPlaza(int contratoId) async {
    final List<dynamic> lista = await _get(
      '/api/contratos/$contratoId/cambios-plaza',
    );
    return lista.map((json) => CambioPlaza.desdeJson(json)).toList();
  }

  // ---- Recibos (gestor) ----

  // RF-34. estado: PENDIENTE, IMPAGADO o PAGADO; null para todos.
  Future<List<Recibo>> obtenerRecibos({
    required int aparcamientoId,
    String? estado,
  }) async {
    final parametros = {
      'aparcamientoId': '$aparcamientoId',
      // «?» delante del valor: la clave solo se añade si estado no es null
      'estado': ?estado,
    };

    final List<dynamic> lista = await _get(
      '/api/recibos?${Uri(queryParameters: parametros).query}',
    );
    return lista.map((json) => Recibo.desdeJson(json)).toList();
  }

  // RF-32. formaPago: EFECTIVO o TRANSFERENCIA_BIZUM. 409 si ya está pagado.
  Future<Recibo> pagarRecibo(
    int reciboId, {
    required DateTime fechaPago,
    required String formaPago,
  }) async {
    return Recibo.desdeJson(
      await _patch('/api/recibos/$reciboId/pagar', {
        'fechaPago': fechaParaApi(fechaPago),
        'formaPago': formaPago,
      }),
    );
  }

  // RF-35. Ojo: el backend suma TODOS los aparcamientos del gestor, no
  // admite filtrar por uno
  Future<Ingresos> obtenerIngresos({
    required DateTime desde,
    required DateTime hasta,
  }) async {
    final consulta = Uri(
      queryParameters: {
        'desde': fechaParaApi(desde),
        'hasta': fechaParaApi(hasta),
      },
    ).query;
    return Ingresos.desdeJson(await _get('/api/recibos/ingresos?$consulta'));
  }

  // RF-28 y RF-33 a mano: marca los impagados y genera los recibos que falten.
  // También en TODOS los aparcamientos del gestor.
  Future<Generacion> generarRecibos() async {
    return Generacion.desdeJson(await _post('/api/recibos/generar', null));
  }

  // ---- Usuario autenticado: su perfil y lo suyo ----

  // RF-27
  Future<List<Contrato>> obtenerMisContratos() async {
    final List<dynamic> lista = await _get('/api/perfil/contratos');
    return lista.map((json) => Contrato.desdeJson(json)).toList();
  }

  // RF-24. Histórico de plazas de un contrato propio
  Future<List<CambioPlaza>> obtenerMisCambiosPlaza(int contratoId) async {
    final List<dynamic> lista = await _get(
      '/api/perfil/contratos/$contratoId/cambios-plaza',
    );
    return lista.map((json) => CambioPlaza.desdeJson(json)).toList();
  }

  // RF-36
  Future<List<Recibo>> obtenerMisRecibos() async {
    final List<dynamic> lista = await _get('/api/perfil/recibos');
    return lista.map((json) => Recibo.desdeJson(json)).toList();
  }

  // RF-09. Crear, modificar y borrar solo lo puede el rol CLIENTE.
  Future<List<Vehiculo>> obtenerMisVehiculos() async {
    final List<dynamic> lista = await _get('/api/perfil/vehiculos');
    return lista.map((json) => Vehiculo.desdeJson(json)).toList();
  }

  Future<Vehiculo> crearMiVehiculo(DatosVehiculo datos) async {
    return Vehiculo.desdeJson(
      await _post('/api/perfil/vehiculos', datos.aJson()),
    );
  }

  Future<Vehiculo> actualizarMiVehiculo(
    int vehiculoId,
    DatosVehiculo datos,
  ) async {
    return Vehiculo.desdeJson(
      await _put('/api/perfil/vehiculos/$vehiculoId', datos.aJson()),
    );
  }

  // 409 si tiene un contrato activo
  Future<void> eliminarMiVehiculo(int vehiculoId) async {
    await _delete('/api/perfil/vehiculos/$vehiculoId');
  }

  // RF-04
  Future<Usuario> obtenerPerfil() async {
    return Usuario.desdeJson(await _get('/api/perfil'));
  }

  // El email y el rol no se cambian desde el perfil. Actualiza también el
  // nombre guardado en la sesión, que es el que muestran las barras superiores.
  Future<Usuario> actualizarPerfil({
    required String nombre,
    required String apellidos,
    String? telefono,
  }) async {
    final usuario = Usuario.desdeJson(
      await _put('/api/perfil', {
        'nombre': nombre,
        'apellidos': apellidos,
        'telefono': telefono,
      }),
    );

    _nombre = usuario.nombre;
    return usuario;
  }

  // 400 «La contraseña actual no es correcta» si no coincide
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) async {
    await _put('/api/perfil/contrasena', {
      'contrasenaActual': actual,
      'contrasenaNueva': nueva,
    });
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

  Future<dynamic> _put(String ruta, Object? cuerpo) =>
      _enviar('PUT', ruta, cuerpo: cuerpo);

  Future<dynamic> _patch(String ruta, [Object? cuerpo]) =>
      _enviar('PATCH', ruta, cuerpo: cuerpo);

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

// Una única instancia para toda la aplicación
final ApiServicio api = ApiServicio();
