import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/modelos/cambio_plaza.dart';
import 'package:frontend/pantallas/comunes/historico_plazas.dart';

// El histórico de plazas de un contrato (RF-24), con datos fijos en lugar de
// la API
void main() {
  final cambios = [
    CambioPlaza(
      fecha: DateTime(2026, 12, 1),
      plantaAnterior: 'Sótano 1',
      plazaAnterior: 'S1-02',
      plantaNueva: 'Planta baja',
      plazaNueva: 'PB-01',
    ),
    CambioPlaza(
      fecha: DateTime(2026, 12, 21),
      plantaAnterior: 'Planta baja',
      plazaAnterior: 'PB-01',
      plantaNueva: 'Planta baja',
      plazaNueva: 'PB-02',
    ),
  ];

  Future<void> mostrar(
    WidgetTester tester,
    List<CambioPlaza> lista, {
    bool ocultarSiVacio = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HistoricoPlazas(
            cambios: Future.value(lista),
            ocultarSiVacio: ocultarSiVacio,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Muestra cada cambio con su fecha, en orden', (tester) async {
    await mostrar(tester, cambios);

    final primero = find.text(
      '01/12/2026: de S1-02 (Sótano 1) a PB-01 (Planta baja)',
    );
    final segundo = find.text(
      '21/12/2026: de PB-01 (Planta baja) a PB-02 (Planta baja)',
    );

    expect(primero, findsOneWidget);
    expect(segundo, findsOneWidget);
    expect(
      tester.getTopLeft(primero).dy,
      lessThan(tester.getTopLeft(segundo).dy),
    );
  });

  testWidgets('Un contrato sin cambios lo dice', (tester) async {
    await mostrar(tester, []);

    expect(find.text('Sin cambios de plaza desde la entrada'), findsOneWidget);
  });

  testWidgets('En la tarjeta del cliente, sin cambios no se muestra nada', (
    tester,
  ) async {
    await mostrar(tester, [], ocultarSiVacio: true);

    expect(find.text('Sin cambios de plaza desde la entrada'), findsNothing);
    expect(find.text('Cambios de plaza'), findsNothing);
  });

  testWidgets('En la tarjeta del cliente, con cambios lleva título', (
    tester,
  ) async {
    await mostrar(tester, cambios, ocultarSiVacio: true);

    expect(find.text('Cambios de plaza'), findsOneWidget);
    expect(find.textContaining('de S1-02'), findsOneWidget);
  });
}
