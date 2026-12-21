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

// Sin esto, las pruebas pintan cada letra como un cuadrado
Future<void> _cargarFuentes() async {
  final fuentes =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';

  Future<ByteData> leer(String nombre) async =>
      ByteData.sublistView(File('$fuentes/$nombre').readAsBytesSync());

  final roboto = FontLoader('Roboto');
  for (final nombre in [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]) {
    roboto.addFont(leer(nombre));
  }
  await roboto.load();

  final iconos = FontLoader('MaterialIcons')
    ..addFont(leer('materialicons-regular.otf'));
  await iconos.load();
}

const _anchos = {'movil': Size(360, 760), 'escritorio': Size(1280, 800)};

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

        await http.runWithClient(() => cuerpo(tester), () => _apiSimulada);
      });
    }

    prueba('Gestor: contrato con cambios de plaza', (tester) async {
      await entrar(tester, 'gestor@giapp.com');
      await tester.tap(find.text('Contratos').last);
      await tester.pumpAndSettle();
      await captura(tester, '${ancho}_gestor_contratos');

      await tester.tap(find.textContaining('Miguel Ruiz'));
      await tester.pumpAndSettle();
      await captura(tester, '${ancho}_gestor_detalle_contrato');
    });

    prueba('Cliente: mis contratos', (tester) async {
      await entrar(tester, 'miguel@giapp.com');
      await captura(tester, '${ancho}_cliente_mis_contratos');
    });
  }
}
