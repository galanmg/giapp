// Capturas de las pantallas para revisar la interfaz (no es una prueba de CI).
//
// Arranca la aplicación entera con una API simulada que responde con datos
// grabados de la API real (carpeta datos/, una subcarpeta por usuario), entra
// como el gestor o como Miguel, navega y guarda cada pantalla en un PNG, en el
// ancho de un móvil (360 px) y en el de un escritorio (1280 px).
//
// Desde frontend/:
//   flutter test test_capturas --update-goldens
// Las imágenes quedan en test_capturas/capturas/ (fuera de Git).
//
// No está en test/ a propósito: el aspecto exacto del texto cambia entre
// sistemas, así que compararlas en GitHub Actions daría fallos falsos.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/main.dart';
import 'package:frontend/servicios/api_servicio.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _datos = 'test_capturas/datos';

// Las rutas que la API simulada no conoce, para completar datos/ si hace falta
final Set<String> _sinDatos = {};

// Responde como la API: el login según el email, y el resto según el token
// (token-gestor o token-miguel) y la ruta, sin mirar los parámetros
final _apiSimulada = MockClient((peticion) async {
  final ruta = peticion.url.path;

  if (ruta == '/api/auth/login') {
    final email = jsonDecode(peticion.body)['email'] as String;
    return _respuesta(File('$_datos/${email.split('@').first}/login.json'));
  }

  final usuario = (peticion.headers['Authorization'] ?? '').replaceFirst(
    'Bearer token-',
    '',
  );
  final fichero = File(
    '$_datos/$usuario/${ruta.substring(1).replaceAll('/', '_')}.json',
  );

  if (peticion.method != 'GET' || !fichero.existsSync()) {
    _sinDatos.add('${peticion.method} $usuario $ruta');
    return http.Response('{"mensaje":"Sin datos grabados"}', 404);
  }

  return _respuesta(fichero);
});

http.Response _respuesta(File fichero) => http.Response.bytes(
  fichero.readAsBytesSync(),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

// Sin esto, las pruebas pintan cada letra como un cuadrado: las fuentes del
// pubspec no se cargan solas en una prueba
Future<void> _cargarFuentes() async {
  final material =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';

  Future<void> cargar(String familia, List<String> ficheros) async {
    final cargador = FontLoader(familia);
    for (final fichero in ficheros) {
      cargador.addFont(
        Future.value(ByteData.sublistView(File(fichero).readAsBytesSync())),
      );
    }
    await cargador.load();
  }

  await cargar('Barlow', [
    'assets/fuentes/Barlow-Regular.ttf',
    'assets/fuentes/Barlow-Medium.ttf',
    'assets/fuentes/Barlow-SemiBold.ttf',
  ]);
  await cargar('BarlowSemiCondensed', [
    'assets/fuentes/BarlowSemiCondensed-SemiBold.ttf',
    'assets/fuentes/BarlowSemiCondensed-Bold.ttf',
  ]);
  // Roboto, por si algún widget de Material no hereda la fuente del tema
  await cargar('Roboto', [
    '$material/roboto-regular.ttf',
    '$material/roboto-medium.ttf',
    '$material/roboto-bold.ttf',
  ]);
  await cargar('MaterialIcons', ['$material/materialicons-regular.otf']);
}

// Más altas que una pantalla real, para ver las listas enteras en una imagen
const _anchos = {'movil': Size(360, 900), 'escritorio': Size(1280, 900)};

void main() {
  setUpAll(_cargarFuentes);

  tearDownAll(() {
    if (_sinDatos.isNotEmpty) {
      // ignore: avoid_print
      print('Rutas sin datos grabados:\n  ${_sinDatos.join('\n  ')}');
    }
  });

  Future<void> captura(WidgetTester tester, String nombre) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('capturas/$nombre.png'),
    );
  }

  Future<void> entrar(WidgetTester tester, String email) async {
    api.cerrarSesion();
    await tester.pumpWidget(const AplicacionGiapp());
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Email'), email);
    await tester.enterText(
      find.widgetWithText(TextField, 'Contraseña'),
      'giapp1234',
    );
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
  }

  for (final MapEntry(key: ancho, value: tamano) in _anchos.entries) {
    void prueba(String nombre, Future<void> Function(WidgetTester) cuerpo) {
      testWidgets('$nombre ($ancho)', (tester) async {
        tester.view.physicalSize = tamano;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        // En las pruebas, Flutter pinta las sombras como líneas negras gruesas.
        // Hay que dejarlo como estaba al terminar, o la prueba falla.
        debugDisableShadows = false;
        try {
          await http.runWithClient(() => cuerpo(tester), () => _apiSimulada);
        } finally {
          debugDisableShadows = true;
        }
      });
    }

    // Una sección o «Mi perfil»: en el móvil son iconos con descripción
    // emergente (la etiqueta puede ser otra, como «Parking»); en escritorio,
    // textos del panel lateral
    Finder opcion(String nombre) {
      final porDescripcion = find.byTooltip(nombre);
      return porDescripcion.evaluate().isNotEmpty
          ? porDescripcion.first
          : find.text(nombre).first;
    }

    Future<void> tocar(WidgetTester tester, Finder donde) async {
      await tester.tap(donde);
      await tester.pumpAndSettle();
    }

    Future<void> volver(WidgetTester tester) async {
      await tocar(tester, find.byType(BackButton).last);
    }

    prueba('Acceso y registro', (tester) async {
      api.cerrarSesion();
      await tester.pumpWidget(const AplicacionGiapp());
      await tester.pumpAndSettle();
      await captura(tester, '${ancho}_01_acceso');

      await tocar(tester, find.text('¿No tienes cuenta? Regístrate'));
      await captura(tester, '${ancho}_02_registro');
    });

    prueba('Recorrido del gestor', (tester) async {
      await entrar(tester, 'gestor@giapp.com');
      await captura(tester, '${ancho}_10_gestor_plazas');

      await tocar(tester, find.text('S1-02').first);
      await captura(tester, '${ancho}_11_gestor_ficha_plaza');
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      await tocar(tester, opcion('Clientes'));
      await captura(tester, '${ancho}_12_gestor_clientes');
      await tocar(tester, find.textContaining('Miguel').first);
      await captura(tester, '${ancho}_13_gestor_detalle_cliente');
      await volver(tester);

      await tocar(tester, opcion('Contratos'));
      await captura(tester, '${ancho}_14_gestor_contratos');
      await tocar(tester, find.textContaining('Miguel Ruiz'));
      await captura(tester, '${ancho}_15_gestor_detalle_contrato');
      await volver(tester);
      await tocar(tester, find.text('Nuevo contrato'));
      await captura(tester, '${ancho}_16_gestor_nuevo_contrato');
      await volver(tester);

      await tocar(tester, opcion('Recibos'));
      await captura(tester, '${ancho}_17_gestor_recibos');

      await tocar(tester, opcion('Aparcamiento'));
      await captura(tester, '${ancho}_18_gestor_aparcamiento');

      await tocar(tester, opcion('Mi perfil'));
      await captura(tester, '${ancho}_19_perfil');
    });

    prueba('Recorrido del cliente', (tester) async {
      await entrar(tester, 'miguel@giapp.com');
      await captura(tester, '${ancho}_20_cliente_mis_contratos');

      await tocar(tester, opcion('Mis recibos'));
      await captura(tester, '${ancho}_21_cliente_mis_recibos');

      await tocar(tester, opcion('Mis vehículos'));
      await captura(tester, '${ancho}_22_cliente_mis_vehiculos');
    });
  }
}
