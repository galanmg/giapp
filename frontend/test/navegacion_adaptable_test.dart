import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/pantallas/comunes/navegacion_adaptable.dart';

void main() {
  Widget aplicacion() {
    return MaterialApp(
      home: NavegacionAdaptable(
        contexto: 'Juan Bosco',
        indice: 0,
        alCambiar: (_) {},
        secciones: [
          Seccion(
            icono: Icons.grid_view,
            etiqueta: 'Uno',
            construir: () => const Text('Contenido uno'),
          ),
          Seccion(
            icono: Icons.local_parking,
            etiqueta: 'Aparcamiento',
            etiquetaCorta: 'Parking',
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
    expect(find.byType(PanelLateral), findsNothing);
    expect(find.text('Contenido uno'), findsOneWidget);
  });

  testWidgets('A partir de 800 px la navegación va en el panel lateral', (
    tester,
  ) async {
    await conAncho(tester, 1000);

    expect(find.byType(PanelLateral), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Contenido uno'), findsOneWidget);
  });

  testWidgets('En el móvil, la barra inferior usa el nombre corto', (
    tester,
  ) async {
    await conAncho(tester, 360);

    final barra = find.byType(NavigationBar);
    expect(
      find.descendant(of: barra, matching: find.text('Parking')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: barra, matching: find.text('Aparcamiento')),
      findsNothing,
    );
  });

  testWidgets('En escritorio, el panel usa el nombre completo', (tester) async {
    await conAncho(tester, 1000);

    final panel = find.byType(PanelLateral);
    expect(
      find.descendant(of: panel, matching: find.text('Aparcamiento')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: panel, matching: find.text('GIAPP')),
      findsOneWidget,
    );
  });

  testWidgets('El título dice la sección y dónde se está, en los dos anchos', (
    tester,
  ) async {
    for (final ancho in [360.0, 1000.0]) {
      await conAncho(tester, ancho);

      // En escritorio, «Uno» sale también en el panel lateral
      expect(find.text('Uno'), findsAtLeastNWidgets(1));
      expect(find.text('Juan Bosco'), findsOneWidget);
    }
  });
}
