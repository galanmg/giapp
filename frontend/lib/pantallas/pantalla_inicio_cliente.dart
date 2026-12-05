import 'package:flutter/material.dart';

import '../servicios/api_servicio.dart';
import 'comunes/navegacion_adaptable.dart';
import 'comunes/sesion.dart';
import 'pantalla_mis_contratos.dart';
import 'pantalla_mis_recibos.dart';
import 'pantalla_mis_vehiculos.dart';
import 'pantalla_perfil.dart';

// Inicio del cliente: sus contratos, recibos y vehículos, y su perfil
class PantallaInicioCliente extends StatefulWidget {
  const PantallaInicioCliente({super.key});

  @override
  State<PantallaInicioCliente> createState() => _PantallaInicioClienteState();
}

class _PantallaInicioClienteState extends State<PantallaInicioCliente> {
  int _indice = 0;

  @override
  Widget build(BuildContext context) {
    return NavegacionAdaptable(
      barraSuperior: AppBar(
        title: Text(api.nombre ?? ''),
        actions: const [BotonCerrarSesion()],
      ),
      indice: _indice,
      alCambiar: (indice) => setState(() => _indice = indice),
      secciones: [
        Seccion(
          icono: Icons.description,
          etiqueta: 'Mis contratos',
          construir: () => const PantallaMisContratos(),
        ),
        Seccion(
          icono: Icons.receipt_long,
          etiqueta: 'Mis recibos',
          construir: () => const PantallaMisRecibos(),
        ),
        Seccion(
          icono: Icons.directions_car,
          etiqueta: 'Mis vehículos',
          construir: () => const PantallaMisVehiculos(),
        ),
        Seccion(
          icono: Icons.person,
          etiqueta: 'Perfil',
          // Al cambiar el nombre, se vuelve a pintar la barra superior con
          // el nuevo (api.nombre ya está actualizado)
          construir: () =>
              PantallaPerfil(alCambiarNombre: () => setState(() {})),
        ),
      ],
    );
  }
}
