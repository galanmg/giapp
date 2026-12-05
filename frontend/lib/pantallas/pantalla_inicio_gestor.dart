import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../servicios/api_servicio.dart';
import 'comunes/navegacion_adaptable.dart';
import 'comunes/seccion_provisional.dart';
import 'comunes/sesion.dart';
import 'comunes/vista_error.dart';
import 'pantalla_plazas.dart';

// Inicio del gestor. Primero carga sus aparcamientos: todas las secciones
// trabajan sobre el que esté elegido (api.aparcamientoActual).
class PantallaInicioGestor extends StatefulWidget {
  const PantallaInicioGestor({super.key});

  @override
  State<PantallaInicioGestor> createState() => _PantallaInicioGestorState();
}

class _PantallaInicioGestorState extends State<PantallaInicioGestor> {
  late Future<List<Aparcamiento>> _aparcamientos = api.obtenerAparcamientos();
  int _indice = 0;

  void _recargar() {
    // Con llaves: con una flecha, la asignación devolvería el Future y
    // setState lo rechaza (no puede recibir trabajo asíncrono)
    setState(() {
      _aparcamientos = api.obtenerAparcamientos();
    });
  }

  void _elegir(Aparcamiento aparcamiento) {
    setState(() => api.aparcamientoActual = aparcamiento);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Aparcamiento>>(
      future: _aparcamientos,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: _barraSuperior(const []),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: _barraSuperior(const []),
            body: VistaError(error: snapshot.error, alReintentar: _recargar),
          );
        }

        final aparcamientos = snapshot.data ?? [];

        if (aparcamientos.isEmpty) {
          return Scaffold(
            appBar: _barraSuperior(const []),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Todavía no tienes ningún aparcamiento dado de alta',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        return NavegacionAdaptable(
          barraSuperior: _barraSuperior(aparcamientos),
          indice: _indice,
          alCambiar: (indice) => setState(() => _indice = indice),
          // Al cambiar de aparcamiento, la sección se crea de nuevo y recarga
          claveContenido: ValueKey(api.aparcamientoActual!.id),
          secciones: [
            Seccion(
              icono: Icons.grid_view,
              etiqueta: 'Plazas',
              construir: () => const PantallaPlazas(),
            ),
            Seccion(
              icono: Icons.people,
              etiqueta: 'Clientes',
              construir: () => const SeccionProvisional(
                titulo: 'Clientes',
                icono: Icons.people,
              ),
            ),
            Seccion(
              icono: Icons.description,
              etiqueta: 'Contratos',
              construir: () => const SeccionProvisional(
                titulo: 'Contratos',
                icono: Icons.description,
              ),
            ),
            Seccion(
              icono: Icons.receipt_long,
              etiqueta: 'Recibos',
              construir: () => const SeccionProvisional(
                titulo: 'Recibos',
                icono: Icons.receipt_long,
              ),
            ),
          ],
        );
      },
    );
  }

  PreferredSizeWidget _barraSuperior(List<Aparcamiento> aparcamientos) {
    return AppBar(
      title: Text(api.nombre ?? ''),
      actions: [
        // Con un solo aparcamiento no hay nada que elegir
        if (aparcamientos.length > 1) _selectorAparcamiento(aparcamientos),
        const BotonCerrarSesion(),
      ],
    );
  }

  Widget _selectorAparcamiento(List<Aparcamiento> aparcamientos) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: api.aparcamientoActual!.id,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down),
          onChanged: (id) => _elegir(
            aparcamientos.firstWhere((aparcamiento) => aparcamiento.id == id),
          ),
          items: [
            for (final aparcamiento in aparcamientos)
              DropdownMenuItem(
                value: aparcamiento.id,
                child: Text(
                  aparcamiento.nombre,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
