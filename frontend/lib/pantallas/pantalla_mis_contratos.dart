import 'package:flutter/material.dart';

import '../modelos/cambio_plaza.dart';
import '../modelos/contrato.dart';
import '../servicios/api_servicio.dart';
import '../servicios/formato.dart';
import '../tema.dart';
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

  // Un contrato activo lleva arriba el bloque azul «Mi plaza» del wireframe
  // P10, con la plaza en grande; los terminados, una cabecera blanca normal
  Widget _tarjeta(Contrato contrato) {
    final fechaFin = contrato.fechaFin;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          contrato.activo ? _miPlaza(contrato) : _cabeceraTerminado(contrato),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!contrato.activo) Text('Vehículo: ${contrato.vehiculo}'),
                Text(
                  'Pago ${textoPeriodicidad(contrato.periodicidad).toLowerCase()} · '
                  '${formatearImporte(contrato.precioMensual)} al mes',
                ),
                Text('Entrada el ${formatearFecha(contrato.fechaInicio)}'),
                if (fechaFin != null)
                  Text('Baja el ${formatearFecha(fechaFin)}'),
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
        ],
      ),
    );
  }

  Widget _miPlaza(Contrato contrato) {
    const tenue = TextStyle(color: Color(0xC7F2F4F0), height: 1.45);

    return Container(
      color: ColoresGiapp.azul,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          // El hueco de la plaza, abierto por arriba como en el wireframe
          Container(
            width: 60,
            height: 68,
            decoration: const BoxDecoration(
              color: Color(0x12FFFFFF),
              border: Border(
                left: BorderSide(color: ColoresGiapp.linea, width: 2),
                right: BorderSide(color: ColoresGiapp.linea, width: 2),
                bottom: BorderSide(color: ColoresGiapp.linea, width: 2),
              ),
            ),
            child: Icon(_icono(contrato), color: ColoresGiapp.linea, size: 32),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Plaza ${contrato.plaza}',
                        style: const TextStyle(
                          fontFamily: fuenteTitulos,
                          fontWeight: FontWeight.w600,
                          fontSize: 30,
                          height: 1.05,
                          color: ColoresGiapp.linea,
                        ),
                      ),
                    ),
                    _etiqueta(contrato),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${contrato.planta} · ${contrato.aparcamiento}',
                  style: tenue,
                ),
                Text('Vehículo ${contrato.vehiculo}', style: tenue),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _cabeceraTerminado(Contrato contrato) {
    final textos = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_icono(contrato), color: ColoresGiapp.gris),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Plaza ${contrato.plaza}',
                  style: textos.titleLarge,
                ),
              ),
              _etiqueta(contrato),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${contrato.planta} · ${contrato.aparcamiento}',
            style: const TextStyle(color: ColoresGiapp.gris),
          ),
        ],
      ),
    );
  }

  // Un coche ocupa las dos medias plazas; una moto, una
  IconData _icono(Contrato contrato) =>
      contrato.ocupacion == 2 ? Icons.directions_car : Icons.two_wheeler;

  Widget _etiqueta(Contrato contrato) => EtiquetaEstado(
    texto: textoEstadoContrato(contrato.estado),
    color: colorEstadoContrato(contrato.estado),
  );
}
