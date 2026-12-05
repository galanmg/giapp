import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/servicios/formato.dart';

void main() {
  test('Las fechas se muestran como dd/MM/yyyy', () {
    expect(formatearFecha(DateTime(2026, 3, 1)), '01/03/2026');
    expect(formatearFecha(DateTime(2026, 12, 31)), '31/12/2026');
  });

  test('Los importes se muestran en euros con formato español', () {
    // El espacio antes de € es uno de no separación (U+00A0), como en es_ES
    expect(formatearImporte(45), '45,00 €');
    expect(formatearImporte(40.5), '40,50 €');
    expect(formatearImporte(1234.5), '1.234,50 €');
  });

  test('Las fechas ISO de la API se leen como DateTime', () {
    expect(leerFecha('2026-03-01'), DateTime(2026, 3, 1));
    expect(leerFechaOpcional(null), isNull);
  });
}
