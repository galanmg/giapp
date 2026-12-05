import 'package:intl/intl.dart';

// Formatos para mostrar datos en pantalla. Los cálculos los hace siempre el
// servidor: aquí solo se presentan.

final DateFormat _fecha = DateFormat('dd/MM/yyyy');

final NumberFormat _euros = NumberFormat.currency(
  locale: 'es_ES',
  symbol: '€',
  decimalDigits: 2,
);

// 01/03/2026
String formatearFecha(DateTime fecha) => _fecha.format(fecha);

// 45,00 €
String formatearImporte(num importe) => _euros.format(importe);

// Y las recibe igual: solo la fecha, sin hora
final DateFormat _fechaApi = DateFormat('yyyy-MM-dd');

String fechaParaApi(DateTime fecha) => _fechaApi.format(fecha);

// La API manda las fechas como texto ISO: "2026-03-01"
DateTime leerFecha(String texto) => DateTime.parse(texto);

DateTime? leerFechaOpcional(String? texto) =>
    texto == null ? null : DateTime.parse(texto);
