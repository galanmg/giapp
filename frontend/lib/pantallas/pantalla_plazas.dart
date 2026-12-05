import 'package:flutter/material.dart';

import '../modelos/plaza.dart';
import '../servicios/api_servicio.dart';
import 'comunes/vista_error.dart';

// Sección Plazas del inicio del gestor: las plazas del aparcamiento elegido.
// No lleva barra superior propia: la pone la pantalla de inicio.
class PantallaPlazas extends StatefulWidget {
  const PantallaPlazas({super.key});

  @override
  State<PantallaPlazas> createState() => _PantallaPlazasState();
}

class _PantallaPlazasState extends State<PantallaPlazas> {
  late Future<List<Plaza>> _plazas = _cargar();

  Future<List<Plaza>> _cargar() {
    return api.obtenerPlazas(aparcamientoId: api.aparcamientoActual!.id);
  }

  void _recargar() {
    setState(() => _plazas = _cargar());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Row(
            children: [
              Expanded(child: Text(api.aparcamientoActual!.nombre)),
              IconButton(
                onPressed: _recargar,
                icon: const Icon(Icons.refresh),
                tooltip: 'Recargar',
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Plaza>>(
            future: _plazas,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return VistaError(
                  error: snapshot.error,
                  alReintentar: _recargar,
                );
              }

              final plazas = snapshot.data ?? [];

              if (plazas.isEmpty) {
                return const Center(child: Text('No hay plazas registradas'));
              }

              return ListView.separated(
                itemCount: plazas.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, indice) {
                  final plaza = plazas[indice];
                  final fueraDeServicio = plaza.estado != 'DISPONIBLE';

                  return ListTile(
                    leading: Icon(
                      plaza.admiteCoche
                          ? Icons.directions_car
                          : Icons.two_wheeler,
                      color: fueraDeServicio
                          ? Theme.of(context).disabledColor
                          : Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(plaza.numero),
                    subtitle: Text(
                      '${plaza.planta} · ${plaza.capacidad} medias plazas',
                    ),
                    trailing: fueraDeServicio
                        ? const Chip(label: Text('Fuera de servicio'))
                        : null,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
