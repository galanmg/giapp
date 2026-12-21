import 'package:flutter/material.dart';

import '../modelos/cambio_plaza.dart';
import '../modelos/contrato.dart';
import '../servicios/api_servicio.dart';
import '../servicios/formato.dart';
import 'comunes/estados.dart';
import 'comunes/historico_plazas.dart';
import 'comunes/vista_error.dart';

// Sección Mis contratos del cliente (RF-27): sus contratos de todos los
// aparcamientos en los que es cliente, los activos primero. Si un contrato ha
// cambiado de plaza, su tarjeta muestra los cambios (RF-24).
class PantallaMisContratos extends StatefulWidget {
  const PantallaMisContratos({super.key});

  @override
  State<PantallaMisContratos> createState() => _PantallaMisContratosState();
}

class _PantallaMisContratosState extends State<PantallaMisContratos> {
  late Future<List<Contrato>> _contratos = api.obtenerMisContratos();

  // RF-24. El histórico de cada contrato, pedido una vez por contrato y no en
  // cada repintado. Se vacía al recargar.
  final Map<int, Future<List<CambioPlaza>>> _cambios = {};

  Future<void> _recargar() async {
    final nuevos = api.obtenerMisContratos();
    setState(() {
      _contratos = nuevos;
      _cambios.clear();
    });
    await nuevos.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Contrato>>(
      future: _contratos,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return VistaError(error: snapshot.error, alReintentar: _recargar);
        }

        // El backend los da por fecha de entrada; los activos, arriba. Con dos
        // filtros y no con sort, que no garantiza conservar ese orden.
        final todos = snapshot.data ?? [];
        final contratos = [
          ...todos.where((contrato) => contrato.activo),
          ...todos.where((contrato) => !contrato.activo),
        ];

        return RefreshIndicator(
          onRefresh: _recargar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              if (contratos.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Todavía no tienes ningún contrato',
                    textAlign: TextAlign.center,
                  ),
                ),
              for (final contrato in contratos) _tarjeta(contrato),
            ],
          ),
        );
      },
    );
  }

  Widget _tarjeta(Contrato contrato) {
    final textos = Theme.of(context).textTheme;
    final gris = TextStyle(color: Theme.of(context).colorScheme.outline);
    final fechaFin = contrato.fechaFin;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  contrato.ocupacion == 2
                      ? Icons.directions_car
                      : Icons.two_wheeler,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Plaza ${contrato.plaza}',
                    style: textos.titleLarge,
                  ),
                ),
                EtiquetaEstado(
                  texto: textoEstadoContrato(contrato.estado),
                  color: colorEstadoContrato(contrato.estado),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('${contrato.planta} · ${contrato.aparcamiento}', style: gris),
            const SizedBox(height: 12),
            Text('Vehículo: ${contrato.vehiculo}'),
            Text(
              'Pago ${textoPeriodicidad(contrato.periodicidad).toLowerCase()} · '
              '${formatearImporte(contrato.precioMensual)} al mes',
            ),
            Text('Entrada el ${formatearFecha(contrato.fechaInicio)}'),
            if (fechaFin != null) Text('Baja el ${formatearFecha(fechaFin)}'),
            HistoricoPlazas(
              cambios: _cambios.putIfAbsent(
                contrato.id,
                () => api.obtenerMisCambiosPlaza(contrato.id),
              ),
              ocultarSiVacio: true,
            ),
          ],
        ),
      ),
    );
  }
}
