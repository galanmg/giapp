import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'pantallas/pantalla_login.dart';
import 'servicios/api_servicio.dart';

// Da acceso al navegador desde fuera de los widgets. La usa el aviso de sesión
// caducada para volver al login desde cualquier pantalla.
final GlobalKey<NavigatorState> navegador = GlobalKey<NavigatorState>();

void main() {
  // Un 401 en cualquier petición: fuera todas las pantallas y al login
  api.alCaducarSesion = () {
    navegador.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const PantallaLogin(
          aviso: 'Tu sesión ya no es válida. Vuelve a entrar',
        ),
      ),
      (_) => false,
    );
  };

  runApp(const AplicacionGiapp());
}

class AplicacionGiapp extends StatelessWidget {
  const AplicacionGiapp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GIAPP',
      debugShowCheckedModeBanner: false,
      navigatorKey: navegador,
      // Calendarios, botones estándar y tooltips de Material en español
      locale: const Locale('es', 'ES'),
      supportedLocales: const [Locale('es', 'ES')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: const PantallaLogin(),
    );
  }
}
