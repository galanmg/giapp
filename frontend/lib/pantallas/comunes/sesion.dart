import 'package:flutter/material.dart';

import '../../servicios/api_servicio.dart';
import '../pantalla_login.dart';

// Cierra la sesión y vuelve al login, quitando todas las pantallas anteriores
// para que el botón de volver no lleve de nuevo dentro
void cerrarSesionYSalir(BuildContext context) {
  api.cerrarSesion();

  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const PantallaLogin()),
    (_) => false,
  );
}

// Botón de cerrar sesión para las barras superiores
class BotonCerrarSesion extends StatelessWidget {
  const BotonCerrarSesion({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => cerrarSesionYSalir(context),
      icon: const Icon(Icons.logout),
      tooltip: 'Cerrar sesión',
    );
  }
}
