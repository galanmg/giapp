import 'package:flutter/material.dart';

// Aspecto de GIAPP: la paleta, la tipografía y las piezas de los wireframes de
// la Entrega 2 (docs/wireframes/estilos.css). Todos los colores de la app
// salen de aquí; las pantallas no escriben colores a mano.

abstract final class ColoresGiapp {
  // Paleta
  static const azul = Color(0xFF0A4E96);
  static const azulHondo = Color(0xFF073A70);
  static const azulSuave = Color(0xFFE7EFF8);
  static const linea = Color(0xFFF2F4F0);
  static const amarillo = Color(0xFFF5C542);
  static const papel = Color(0xFFF7F6F3);
  static const blanco = Color(0xFFFFFFFF);
  static const tinta = Color(0xFF1A1D21);
  static const gris = Color(0xFF6B6F76);
  static const grisClaro = Color(0xFF9B9EA4);
  static const borde = Color(0xFFDDD9D2);

  // Estados: siempre color y texto, nunca el color solo
  static const ok = Color(0xFF1C7C4A);
  static const okFondo = Color(0xFFE3F3E9);
  static const aviso = Color(0xFFA06500);
  static const avisoFondo = Color(0xFFFBF0DA);
  static const mal = Color(0xFFB4232B);
  static const malFondo = Color(0xFFFBE6E7);
}

// Barlow para el texto y Barlow Semi Condensed para títulos y botones, como en
// los wireframes. Los ficheros están en assets/fuentes (licencia OFL).
const fuenteTexto = 'Barlow';
const fuenteTitulos = 'BarlowSemiCondensed';

// La cifra grande de las métricas de los wireframes (.metrica .cifra): los
// ingresos del gestor
const estiloCifra = TextStyle(
  fontFamily: fuenteTitulos,
  fontWeight: FontWeight.w600,
  fontSize: 38,
  height: 1.05,
  color: ColoresGiapp.tinta,
);

const _radioTarjeta = BorderRadius.all(Radius.circular(6));
const _radioControl = BorderRadius.all(Radius.circular(4));

const _textoBoton = TextStyle(
  fontFamily: fuenteTitulos,
  fontWeight: FontWeight.w600,
  fontSize: 17,
  letterSpacing: 0.3,
);

ThemeData temaGiapp() {
  final colores =
      ColorScheme.fromSeed(
        seedColor: ColoresGiapp.azul,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      ).copyWith(
        primary: ColoresGiapp.azul,
        onPrimary: ColoresGiapp.linea,
        primaryContainer: ColoresGiapp.azulSuave,
        onPrimaryContainer: ColoresGiapp.azulHondo,
        secondary: ColoresGiapp.amarillo,
        onSecondary: ColoresGiapp.tinta,
        secondaryContainer: ColoresGiapp.azulSuave,
        onSecondaryContainer: ColoresGiapp.azulHondo,
        error: ColoresGiapp.mal,
        onError: ColoresGiapp.blanco,
        errorContainer: ColoresGiapp.malFondo,
        onErrorContainer: ColoresGiapp.mal,
        surface: ColoresGiapp.blanco,
        onSurface: ColoresGiapp.tinta,
        onSurfaceVariant: ColoresGiapp.gris,
        outline: ColoresGiapp.gris,
        outlineVariant: ColoresGiapp.borde,
        // Sin el tinte lila de Material 3 en tarjetas, menús y diálogos
        surfaceTint: Colors.transparent,
        surfaceContainerLowest: ColoresGiapp.blanco,
        surfaceContainerLow: ColoresGiapp.blanco,
        surfaceContainer: ColoresGiapp.blanco,
        surfaceContainerHigh: ColoresGiapp.blanco,
        surfaceContainerHighest: const Color(0xFFEFEDE8),
      );

  final base = ThemeData(
    colorScheme: colores,
    fontFamily: fuenteTexto,
    scaffoldBackgroundColor: ColoresGiapp.papel,
  );

  TextStyle? titulo(TextStyle? estilo) =>
      estilo?.copyWith(fontFamily: fuenteTitulos, fontWeight: FontWeight.w600);

  final textos = base.textTheme;

  return base.copyWith(
    textTheme: textos.copyWith(
      displaySmall: titulo(textos.displaySmall),
      headlineLarge: titulo(textos.headlineLarge),
      headlineMedium: titulo(textos.headlineMedium),
      headlineSmall: titulo(textos.headlineSmall),
      titleLarge: titulo(textos.titleLarge),
      titleMedium: titulo(textos.titleMedium)?.copyWith(fontSize: 17),
      titleSmall: titulo(textos.titleSmall)?.copyWith(fontSize: 15),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ColoresGiapp.azul,
      foregroundColor: ColoresGiapp.linea,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: fuenteTitulos,
        fontWeight: FontWeight.w600,
        fontSize: 21,
        color: ColoresGiapp.linea,
      ),
    ),
    cardTheme: const CardThemeData(
      color: ColoresGiapp.blanco,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: _radioTarjeta,
        side: BorderSide(color: ColoresGiapp.borde),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: ColoresGiapp.blanco,
      shape: RoundedRectangleBorder(borderRadius: _radioTarjeta),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: ColoresGiapp.blanco,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: const RoundedRectangleBorder(borderRadius: _radioControl),
        textStyle: _textoBoton,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ColoresGiapp.azul,
        backgroundColor: ColoresGiapp.blanco,
        side: const BorderSide(color: ColoresGiapp.borde),
        shape: const RoundedRectangleBorder(borderRadius: _radioControl),
        textStyle: _textoBoton,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ColoresGiapp.azul,
        shape: const RoundedRectangleBorder(borderRadius: _radioControl),
        textStyle: const TextStyle(
          fontFamily: fuenteTexto,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: ColoresGiapp.azul,
      foregroundColor: ColoresGiapp.linea,
      shape: RoundedRectangleBorder(borderRadius: _radioControl),
      extendedTextStyle: _textoBoton,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: ColoresGiapp.blanco,
      border: OutlineInputBorder(
        borderRadius: _radioControl,
        borderSide: BorderSide(color: ColoresGiapp.borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: _radioControl,
        borderSide: BorderSide(color: ColoresGiapp.borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: _radioControl,
        borderSide: BorderSide(color: ColoresGiapp.azul, width: 2),
      ),
      // Desactivado (por ejemplo, «Elige antes el cliente»): mismo borde
      // sobre el fondo papel, para que se note que aún no se puede usar
      disabledBorder: OutlineInputBorder(
        borderRadius: _radioControl,
        borderSide: BorderSide(color: ColoresGiapp.borde),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: _radioControl,
        borderSide: BorderSide(color: ColoresGiapp.mal),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: _radioControl,
        borderSide: BorderSide(color: ColoresGiapp.mal, width: 2),
      ),
      helperStyle: TextStyle(color: ColoresGiapp.gris),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: ColoresGiapp.blanco,
      selectedColor: ColoresGiapp.azulSuave,
      side: const BorderSide(color: ColoresGiapp.borde),
      shape: const RoundedRectangleBorder(borderRadius: _radioControl),
      labelStyle: const TextStyle(
        fontFamily: fuenteTexto,
        color: ColoresGiapp.tinta,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: ColoresGiapp.blanco,
      indicatorColor: ColoresGiapp.azulSuave,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (estados) => TextStyle(
          fontFamily: fuenteTexto,
          fontSize: 12,
          fontWeight: estados.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
          color: estados.contains(WidgetState.selected)
              ? ColoresGiapp.azul
              : ColoresGiapp.gris,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (estados) => IconThemeData(
          color: estados.contains(WidgetState.selected)
              ? ColoresGiapp.azul
              : ColoresGiapp.gris,
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(color: ColoresGiapp.borde),
    snackBarTheme: const SnackBarThemeData(backgroundColor: ColoresGiapp.tinta),
  );
}
