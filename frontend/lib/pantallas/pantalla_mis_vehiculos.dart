import 'package:flutter/material.dart';

import '../modelos/vehiculo.dart';
import '../servicios/api_servicio.dart';
import 'comunes/confirmar.dart';
import 'comunes/dialogo_vehiculo.dart';
import 'comunes/mensajes.dart';
import 'comunes/vista_error.dart';

// Sección Mis vehículos del cliente (RF-09): sus vehículos con alta, edición
// y borrado. Usa el mismo diálogo de vehículo que el gestor, pero contra
// /api/perfil/vehiculos.
class PantallaMisVehiculos extends StatefulWidget {
  const PantallaMisVehiculos({super.key});

  @override
  State<PantallaMisVehiculos> createState() => _PantallaMisVehiculosState();
}

class _PantallaMisVehiculosState extends State<PantallaMisVehiculos> {
  late Future<List<Vehiculo>> _vehiculos = api.obtenerMisVehiculos();

  // Mientras se borra un vehículo, sus botones no responden: así no se
  // envía dos veces el mismo borrado
  bool _borrando = false;

  Future<void> _recargar() async {
    final nuevos = api.obtenerMisVehiculos();
    setState(() {
      _vehiculos = nuevos;
    });
    await nuevos.then((_) {}, onError: (_) {});
  }

  Future<void> _nuevo() async {
    final creado = await mostrarDialogoVehiculo(
      context,
      guardar: api.crearMiVehiculo,
    );

    if (creado == null || !mounted) return;
    _recargar();
    mostrarAviso(context, 'Vehículo ${creado.matricula} añadido');
  }

  Future<void> _modificar(Vehiculo vehiculo) async {
    final modificado = await mostrarDialogoVehiculo(
      context,
      vehiculo: vehiculo,
      guardar: (datos) => api.actualizarMiVehiculo(vehiculo.id, datos),
    );

    if (modificado == null || !mounted) return;
    _recargar();
    mostrarAviso(context, 'Vehículo ${modificado.matricula} modificado');
  }

  Future<void> _borrar(Vehiculo vehiculo) async {
    final confirmado = await confirmar(
      context,
      titulo: '¿Borrar el vehículo ${vehiculo.matricula}?',
      texto: 'No se puede deshacer.',
      textoConfirmar: 'Borrar',
    );

    if (!confirmado || !mounted) return;

    setState(() => _borrando = true);

    try {
      await api.eliminarMiVehiculo(vehiculo.id);
      if (!mounted) return;
      _recargar();
      mostrarAviso(context, 'Vehículo ${vehiculo.matricula} borrado');
    } catch (e) {
      // 409 si tiene un contrato activo
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _borrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold propio solo para el botón flotante
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevo,
        icon: const Icon(Icons.add),
        label: const Text('Vehículo'),
      ),
      body: FutureBuilder<List<Vehiculo>>(
        future: _vehiculos,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return VistaError(error: snapshot.error, alReintentar: _recargar);
          }

          final vehiculos = snapshot.data ?? [];

          return RefreshIndicator(
            onRefresh: _recargar,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 88),
              children: [
                if (vehiculos.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Todavía no has registrado ningún vehículo',
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final vehiculo in vehiculos)
                  ListTile(
                    leading: Icon(
                      vehiculo.esCoche
                          ? Icons.directions_car
                          : Icons.two_wheeler,
                    ),
                    title: Text(vehiculo.matricula),
                    subtitle: Text('${vehiculo.marca} ${vehiculo.modelo}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: _borrando
                              ? null
                              : () => _modificar(vehiculo),
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: 'Modificar',
                        ),
                        IconButton(
                          onPressed: _borrando ? null : () => _borrar(vehiculo),
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Borrar',
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
