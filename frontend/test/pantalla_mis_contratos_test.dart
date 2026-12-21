import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/pantallas/pantalla_mis_contratos.dart';
import 'package:frontend/tema.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Mis contratos del cliente con la API simulada: el activo lleva el bloque azul
// «Mi plaza» (wireframe P10) y va primero; los terminados, una tarjeta normal
void main() {
  Map<String, dynamic> contrato({
    required int id,
    required String plaza,
    required String vehiculo,
    String estado = 'ACTIVO',
    String? fechaFin,
    int ocupacion = 2,
  }) => {
    'id': id,
    'fechaInicio': '2026-04-01',
    'fechaFin': fechaFin,
    'periodicidad': 'MENSUAL',
    'precioMensual': 45.00,
    'estado': estado,
    'titular': 'Miguel Ruiz',
    'aparcamiento': 'Juan Bosco',
    'planta': 'Planta baja',
    'plaza': plaza,
    'vehiculo': vehiculo,
    'ocupacion': ocupacion,
  };

  // Contratos tal como los da la API (por fecha de entrada); sin cambios de
  // plaza en ninguno
  Future<void> abrir(WidgetTester tester, List<Map<String, dynamic>> lista) {
    final api = MockClient((peticion) async {
      final cuerpo = peticion.url.path == '/api/perfil/contratos'
          ? jsonEncode(lista)
          : '[]';
      return http.Response.bytes(
        utf8.encode(cuerpo),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    return http.runWithClient(() async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: PantallaMisContratos())),
      );
      await tester.pumpAndSettle();
    }, () => api);
  }

  // ¿Está el texto dentro de un bloque con el fondo azul de GIAPP?
  bool sobreAzul(WidgetTester tester, String texto) {
    return tester
        .widgetList<Container>(
          find.ancestor(of: find.text(texto), matching: find.byType(Container)),
        )
        .any((caja) => caja.color == ColoresGiapp.azul);
  }

  testWidgets('El contrato activo sale en el bloque azul «Mi plaza»', (
    tester,
  ) async {
    await abrir(tester, [
      contrato(id: 1, plaza: 'PB-02', vehiculo: '1234 ABC'),
    ]);

    expect(find.text('Plaza PB-02'), findsOneWidget);
    expect(sobreAzul(tester, 'Plaza PB-02'), isTrue);
    expect(sobreAzul(tester, 'Vehículo 1234 ABC'), isTrue);
    expect(find.text('Activo'), findsOneWidget);
    expect(find.byIcon(Icons.directions_car), findsOneWidget);
  });

  testWidgets('Un contrato terminado no lleva el bloque azul y dice su baja', (
    tester,
  ) async {
    await abrir(tester, [
      contrato(
        id: 1,
        plaza: 'S1-03',
        vehiculo: '5678 DEF',
        estado: 'FINALIZADO',
        fechaFin: '2026-09-30',
        ocupacion: 1,
      ),
    ]);

    expect(sobreAzul(tester, 'Plaza S1-03'), isFalse);
    expect(find.text('Vehículo: 5678 DEF'), findsOneWidget);
    expect(find.text('Baja el 30/09/2026'), findsOneWidget);
    expect(find.text('Finalizado'), findsOneWidget);
    expect(find.byIcon(Icons.two_wheeler), findsOneWidget);
  });

  testWidgets('El activo va primero aunque la API lo dé después', (
    tester,
  ) async {
    await abrir(tester, [
      contrato(
        id: 1,
        plaza: 'S1-03',
        vehiculo: '5678 DEF',
        estado: 'RESCINDIDO',
        fechaFin: '2026-03-31',
      ),
      contrato(id: 2, plaza: 'PB-02', vehiculo: '1234 ABC'),
    ]);

    final activo = tester.getTopLeft(find.text('Plaza PB-02')).dy;
    final rescindido = tester.getTopLeft(find.text('Plaza S1-03')).dy;
    expect(activo, lessThan(rescindido));
  });

  testWidgets('Sin contratos, lo dice', (tester) async {
    await abrir(tester, []);

    expect(find.text('Todavía no tienes ningún contrato'), findsOneWidget);
  });
}
