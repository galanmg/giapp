import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/pantallas/comunes/navegacion_adaptable.dart';

void main() {
  Widget aplicacion() {
    return MaterialApp(
      home: NavegacionAdaptable(
        barraSuperior: AppBar(title: const Text('Prueba')),
        indice: 0,
        alCambiar: (_) {},
        secciones: [
          Seccion(
            icono: Icons.grid_view,
            etiqueta: 'Uno',
            construir: () => const Text('Contenido uno'),
          ),
          Seccion(
            icono: Icons.people,
            etiqueta: 'Dos',
            construir: () => const Text('Contenido dos'),
          ),
        ],
      ),
    );
  }

  Future<void> conAncho(WidgetTester tester, double ancho) async {
    tester.view.physicalSize = Size(ancho, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(aplicacion());
  }

  testWidgets('En una pantalla estrecha la navegación va abajo', (
    tester,
  ) async {
    await conAncho(tester, 400);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Contenido uno'), findsOneWidget);
  });

  testWidgets('A partir de 800 px la navegación va a la izquierda', (
    tester,
  ) async {
    await conAncho(tester, 1000);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Contenido uno'), findsOneWidget);
  });
}
