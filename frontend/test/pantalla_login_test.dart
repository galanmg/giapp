import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/pantallas/pantalla_login.dart';

// Disposición de la pantalla de acceso (wireframe P01), sin red
void main() {
  Future<void> abrir(WidgetTester tester, double ancho, {String? aviso}) async {
    tester.view.physicalSize = Size(ancho, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: PantallaLogin(aviso: aviso)));
  }

  testWidgets('En escritorio, panel de la marca con el subtítulo', (
    tester,
  ) async {
    await abrir(tester, 1280);

    expect(find.text('GIAPP'), findsOneWidget);
    expect(find.text('Gestión integral de aparcamientos'), findsOneWidget);
    expect(find.text('Acceso'), findsOneWidget);
  });

  testWidgets('En el móvil, solo la franja con la marca y el formulario', (
    tester,
  ) async {
    await abrir(tester, 360);

    expect(find.text('GIAPP'), findsOneWidget);
    expect(find.text('Gestión integral de aparcamientos'), findsNothing);
    expect(find.widgetWithText(TextField, 'Email'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Contraseña'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);
  });

  testWidgets('Muestra el aviso con el que se llega (sesión caducada)', (
    tester,
  ) async {
    await abrir(tester, 360, aviso: 'La sesión ha caducado');

    expect(find.text('La sesión ha caducado'), findsOneWidget);
  });
}
