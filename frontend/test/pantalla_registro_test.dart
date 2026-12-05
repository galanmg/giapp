import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/pantallas/pantalla_registro.dart';

// Validación en el cliente del formulario de registro, sin red: si un campo
// no es válido, el formulario no llega a llamar a la API
void main() {
  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PantallaRegistro()));
  }

  Future<void> escribir(WidgetTester tester, String etiqueta, String texto) {
    return tester.enterText(
      find.widgetWithText(TextFormField, etiqueta),
      texto,
    );
  }

  Future<void> enviar(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.pump();
  }

  testWidgets('Con el formulario vacío, avisa de los campos obligatorios', (
    tester,
  ) async {
    await abrir(tester);
    await enviar(tester);

    expect(find.text('El nombre es obligatorio'), findsOneWidget);
    expect(find.text('Los apellidos son obligatorios'), findsOneWidget);
    expect(find.text('El email es obligatorio'), findsOneWidget);
    expect(find.text('La contraseña es obligatoria'), findsOneWidget);
  });

  testWidgets('El teléfono es opcional', (tester) async {
    await abrir(tester);
    await enviar(tester);

    expect(find.text('El teléfono es obligatorio'), findsNothing);
  });

  testWidgets('Rechaza un email sin @ y una contraseña de menos de 8', (
    tester,
  ) async {
    await abrir(tester);
    await escribir(tester, 'Email', 'laura.giapp.com');
    await escribir(tester, 'Contraseña', 'corta');
    await enviar(tester);

    expect(find.text('El email no tiene un formato válido'), findsOneWidget);
    expect(
      find.text('La contraseña debe tener al menos 8 caracteres'),
      findsOneWidget,
    );
  });

  testWidgets('Una contraseña de solo espacios cuenta como vacía', (
    tester,
  ) async {
    await abrir(tester);
    await escribir(tester, 'Contraseña', '          ');
    await enviar(tester);

    expect(find.text('La contraseña es obligatoria'), findsOneWidget);
  });

  testWidgets('Las dos contraseñas tienen que coincidir', (tester) async {
    await abrir(tester);
    await escribir(tester, 'Contraseña', 'giapp1234');
    await escribir(tester, 'Repetir contraseña', 'giapp12345');
    await enviar(tester);

    expect(find.text('Las contraseñas no coinciden'), findsOneWidget);
  });
}
