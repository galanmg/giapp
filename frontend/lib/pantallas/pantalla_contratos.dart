import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../modelos/contrato.dart';
import '../modelos/usuario.dart';
import '../servicios/api_servicio.dart';
import '../servicios/formato.dart';
import 'comunes/estados.dart';
import 'comunes/mensajes.dart';
import 'comunes/vista_error.dart';
import 'pantalla_detalle_contrato.dart';
import 'pantalla_nuevo_contrato.dart';

// Sección Contratos del inicio del gestor: los contratos del aparcamiento
// elegido, filtrados por estado y por cliente (RF-26), el alta (RF-20 a RF-23) y el acceso a su detalle.
class PantallaContratos extends StatefulWidget {
  // El aparcamiento con el que trabaja, que le pasa el inicio del gestor
  final Aparcamiento aparcamiento;

  const PantallaContratos({super.key, required this.aparcamiento});

  @override
  State<PantallaContratos> createState() => _PantallaContratosState();
}

// Filtros por estado: null es «Todos». El filtro lo aplica el backend.
const _filtros = <(String?, String)>[
  ('ACTIVO', 'Activos'),
  ('FINALIZADO', 'Finalizados'),
  ('RESCINDIDO', 'Rescindidos'),
  (null, 'Todos'),
];

class _PantallaContratosState extends State<PantallaContratos> {
  String? _estado = 'ACTIVO';
  // null es «Todos los clientes»
  int? _clienteId;
  late Future<List<Contrato>> _contratos = _cargar();
  // Los clientes activos del aparcamiento, para el desplegable del filtro
  late Future<List<Usuario>> _clientes = _cargarClientes();

  Future<List<Contrato>> _cargar() {
    return api.obtenerContratos(
      aparcamientoId: widget.aparcamiento.id,
      estado: _estado,
      clienteId: _clienteId,
    );
  }

  Future<List<Usuario>> _cargarClientes() {
    return api.obtenerClientes(aparcamientoId: widget.aparcamiento.id);
  }

  Future<void> _recargar() async {
    final nuevos = _cargar();
    setState(() {
      _contratos = nuevos;
    });
    await nuevos.then((_) {}, onError: (_) {});
  }

  void _filtrar(String? estado) {
    _estado = estado;
    _recargar();
  }

  void _filtrarPorCliente(int? clienteId) {
    _clienteId = clienteId;
    _recargar();
  }

  Future<void> _nuevoContrato() async {
    final contrato = await Navigator.of(context).push<Contrato>(
      MaterialPageRoute(
        builder: (_) =>
            PantallaNuevoContrato(aparcamiento: widget.aparcamiento),
      ),
    );

    if (contrato == null || !mounted) return;
    _recargar();
    mostrarAviso(
      context,
      'Contrato creado en la plaza ${contrato.plaza}. También se ha '
      'generado su primer recibo',
    );
  }

  // Al volver del detalle se recarga siempre: puede haber cambiado de estado
  // o de plaza
  Future<void> _abrirContrato(Contrato contrato) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PantallaDetalleContrato(
          contrato: contrato,
          aparcamiento: widget.aparcamiento,
        ),
      ),
    );

    if (mounted) _recargar();
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold propio solo para el botón flotante
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevoContrato,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo contrato'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                for (final (estado, texto) in _filtros)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(texto),
                      selected: _estado == estado,
                      onSelected: (_) => _filtrar(estado),
                    ),
                  ),
                IconButton(
                  onPressed: _recargar,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Recargar',
                ),
              ],
            ),
          ),
          _filtroCliente(),
          Expanded(
            child: FutureBuilder<List<Contrato>>(
              future: _contratos,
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

                final contratos = snapshot.data ?? [];

                return RefreshIndicator(
                  onRefresh: _recargar,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    // Hueco abajo para que el botón flotante no tape el último
                    padding: const EdgeInsets.only(bottom: 88),
                    children: [
                      if (contratos.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'No hay contratos con esos filtros',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      for (final contrato in contratos) _fila(contrato),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Desplegable de clientes. Si no se pueden cargar, la lista sigue
  // funcionando sin este filtro y se ofrece reintentar.
  Widget _filtroCliente() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: FutureBuilder<List<Usuario>>(
            future: _clientes,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return TextButton.icon(
                  onPressed: () => setState(() {
                    _clientes = _cargarClientes();
                  }),
                  icon: const Icon(Icons.refresh),
                  label: const Text('No se han podido cargar los clientes'),
                );
              }

              final clientes = snapshot.data ?? [];

              return DropdownButtonFormField<int?>(
                initialValue: _clienteId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Cliente',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Todos los clientes'),
                  ),
                  for (final cliente in clientes)
                    DropdownMenuItem(
                      value: cliente.id,
                      child: Text(
                        cliente.nombreCompleto,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                // Desactivado mientras se cargan los clientes
                onChanged: snapshot.hasData ? _filtrarPorCliente : null,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _fila(Contrato contrato) {
    final fechaFin = contrato.fechaFin;
    final fechas = fechaFin == null
        ? 'Desde el ${formatearFecha(contrato.fechaInicio)}'
        : 'Del ${formatearFecha(contrato.fechaInicio)} '
              'al ${formatearFecha(fechaFin)}';

    return ListTile(
      onTap: () => _abrirContrato(contrato),
      isThreeLine: true,
      leading: Icon(
        contrato.ocupacion == 2 ? Icons.directions_car : Icons.two_wheeler,
      ),
      title: Text('${contrato.titular} · plaza ${contrato.plaza}'),
      subtitle: Text(
        '${contrato.vehiculo} · ${textoPeriodicidad(contrato.periodicidad)} · '
        '${formatearImporte(contrato.precioMensual)}/mes\n$fechas',
      ),
      trailing: EtiquetaEstado(
        texto: textoEstadoContrato(contrato.estado),
        color: colorEstadoContrato(contrato.estado),
      ),
    );
  }
}
