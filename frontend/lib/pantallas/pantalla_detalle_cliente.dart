import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../modelos/usuario.dart';
import '../modelos/vehiculo.dart';
import '../servicios/api_servicio.dart';
import 'comunes/confirmar.dart';
import 'comunes/dialogo_vehiculo.dart';
import 'comunes/mensajes.dart';
import 'comunes/vista_error.dart';

// Detalle de un cliente del aparcamiento elegido: sus datos, sus vehículos
// (RF-07, RF-08) y la baja en el aparcamiento (RF-06). Devuelve true si se le
// ha dado de baja, para que el listado se recargue.
class PantallaDetalleCliente extends StatefulWidget {
  final Usuario cliente;
  final Aparcamiento aparcamiento;

  const PantallaDetalleCliente({
    super.key,
    required this.cliente,
    required this.aparcamiento,
  });

  @override
  State<PantallaDetalleCliente> createState() => _PantallaDetalleClienteState();
}

class _PantallaDetalleClienteState extends State<PantallaDetalleCliente> {
  late Future<List<Vehiculo>> _vehiculos = _cargarVehiculos();
  bool _dandoDeBaja = false;

  // Mientras se borra un vehículo, sus botones no responden: así no se
  // envía dos veces el mismo borrado
  bool _borrando = false;

  Usuario get _cliente => widget.cliente;

  Future<List<Vehiculo>> _cargarVehiculos() {
    return api.obtenerVehiculosDeCliente(_cliente.id);
  }

  void _recargarVehiculos() {
    setState(() {
      _vehiculos = _cargarVehiculos();
    });
  }

  Future<void> _nuevoVehiculo() async {
    final creado = await mostrarDialogoVehiculo(
      context,
      guardar: (datos) => api.crearVehiculoDeCliente(_cliente.id, datos),
    );

    if (creado == null || !mounted) return;
    _recargarVehiculos();
    mostrarAviso(context, 'Vehículo ${creado.matricula} añadido');
  }

  Future<void> _modificarVehiculo(Vehiculo vehiculo) async {
    final modificado = await mostrarDialogoVehiculo(
      context,
      vehiculo: vehiculo,
      guardar: (datos) => api.actualizarVehiculo(vehiculo.id, datos),
    );

    if (modificado == null || !mounted) return;
    _recargarVehiculos();
    mostrarAviso(context, 'Vehículo ${modificado.matricula} modificado');
  }

  Future<void> _borrarVehiculo(Vehiculo vehiculo) async {
    final confirmado = await confirmar(
      context,
      titulo: '¿Borrar el vehículo ${vehiculo.matricula}?',
      texto: 'Se borra de la cuenta del cliente. No se puede deshacer.',
      textoConfirmar: 'Borrar',
    );

    if (!confirmado || !mounted) return;

    setState(() => _borrando = true);

    try {
      await api.eliminarVehiculo(vehiculo.id);
      if (!mounted) return;
      _recargarVehiculos();
      mostrarAviso(context, 'Vehículo ${vehiculo.matricula} borrado');
    } catch (e) {
      // 409 si tiene un contrato activo: el mensaje del backend lo explica
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _borrando = false);
    }
  }

  Future<void> _darDeBaja() async {
    final aparcamiento = widget.aparcamiento;

    final confirmado = await confirmar(
      context,
      titulo: '¿Dar de baja a ${_cliente.nombreCompleto}?',
      texto:
          'Dejará de ser cliente de ${aparcamiento.nombre}. Su cuenta y sus '
          'vínculos con otros aparcamientos no cambian.',
      textoConfirmar: 'Dar de baja',
    );

    if (!confirmado || !mounted) return;

    setState(() => _dandoDeBaja = true);

    try {
      await api.darDeBajaCliente(
        aparcamientoId: aparcamiento.id,
        clienteId: _cliente.id,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      // 409 si tiene contratos activos en este aparcamiento
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _dandoDeBaja = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(_cliente.nombreCompleto)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.email_outlined),
                      title: Text(_cliente.email),
                    ),
                    ListTile(
                      leading: const Icon(Icons.phone_outlined),
                      title: Text(_cliente.telefono ?? 'Sin teléfono'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: Text('Vehículos', style: textos.titleMedium)),
                  FilledButton.tonalIcon(
                    onPressed: _nuevoVehiculo,
                    icon: const Icon(Icons.add),
                    label: const Text('Añadir'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FutureBuilder<List<Vehiculo>>(
                future: _vehiculos,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (snapshot.hasError) {
                    return VistaError(
                      error: snapshot.error,
                      alReintentar: _recargarVehiculos,
                    );
                  }

                  final vehiculos = snapshot.data ?? [];

                  if (vehiculos.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Este cliente no tiene vehículos'),
                    );
                  }

                  return Card(
                    child: Column(
                      children: [
                        for (final vehiculo in vehiculos)
                          _filaVehiculo(vehiculo),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 32),
              OutlinedButton.icon(
                onPressed: _dandoDeBaja ? null : _darDeBaja,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                icon: const Icon(Icons.person_remove_outlined),
                label: const Text('Dar de baja de este aparcamiento'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filaVehiculo(Vehiculo vehiculo) {
    return ListTile(
      leading: Icon(
        vehiculo.esCoche ? Icons.directions_car : Icons.two_wheeler,
      ),
      title: Text(vehiculo.matricula),
      subtitle: Text('${vehiculo.marca} ${vehiculo.modelo}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: _borrando ? null : () => _modificarVehiculo(vehiculo),
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Modificar',
          ),
          IconButton(
            onPressed: _borrando ? null : () => _borrarVehiculo(vehiculo),
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Borrar',
          ),
        ],
      ),
    );
  }
}
