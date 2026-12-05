import 'package:flutter/material.dart';

import '../servicios/api_servicio.dart';
import 'comunes/navegacion_adaptable.dart';
import 'comunes/seccion_provisional.dart';
import 'comunes/sesion.dart';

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
          construir: () => const SeccionProvisional(
            titulo: 'Mis contratos',
            icono: Icons.description,
          ),
        ),
        Seccion(
          icono: Icons.receipt_long,
          etiqueta: 'Mis recibos',
          construir: () => const SeccionProvisional(
            titulo: 'Mis recibos',
            icono: Icons.receipt_long,
          ),
        ),
        Seccion(
          icono: Icons.directions_car,
          etiqueta: 'Mis vehículos',
          construir: () => const SeccionProvisional(
            titulo: 'Mis vehículos',
            icono: Icons.directions_car,
          ),
        ),
        Seccion(
          icono: Icons.person,
          etiqueta: 'Perfil',
          construir: () =>
              const SeccionProvisional(titulo: 'Perfil', icono: Icons.person),
        ),
      ],
    );
  }
}
