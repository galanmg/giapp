import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../modelos/cambio_plaza.dart';
import '../modelos/contrato.dart';
import '../modelos/plaza.dart';
import '../servicios/api_servicio.dart';
import '../servicios/formato.dart';
import 'comunes/estados.dart';
import 'comunes/historico_plazas.dart';
import 'comunes/mensajes.dart';
import 'comunes/selector_plaza.dart';

// Detalle de un contrato. Si está activo, se puede finalizar o rescindir
// (RF-25) y cambiar de plaza (RF-24), con el histórico de plazas debajo de
// los datos. Los errores del backend, como el 409 de
// capacidad, se muestran en un diálogo para que se lean enteros.
class PantallaDetalleContrato extends StatefulWidget {
  final Contrato contrato;
  final Aparcamiento aparcamiento;

  const PantallaDetalleContrato({
    super.key,
    required this.contrato,
    required this.aparcamiento,
  });

  @override
  State<PantallaDetalleContrato> createState() =>
      _PantallaDetalleContratoState();
}

class _PantallaDetalleContratoState extends State<PantallaDetalleContrato> {
  // Se sustituye por la respuesta del backend tras cada acción
  late Contrato _contrato = widget.contrato;
  bool _ocupado = false;

  // RF-24. Se vuelve a pedir tras cada acción, por si ha sido un cambio de plaza
  late Future<List<CambioPlaza>> _cambios = api.obtenerCambiosPlaza(
    widget.contrato.id,
  );

  Future<void> _finalizar() async {
    final decision = await showDialog<(String, DateTime)>(
      context: context,
      builder: (_) => _DialogoFinalizar(contrato: _contrato),
    );

    if (decision == null || !mounted) return;
    final (estado, fechaFin) = decision;

    await _ejecutar(
      () => api.finalizarContrato(
        _contrato.id,
        fechaFin: fechaFin,
        estado: estado,
      ),
      exito: estado == 'FINALIZADO'
          ? 'Contrato finalizado. La plaza se libera sola'
          : 'Contrato rescindido. La plaza se libera sola',
      tituloError: 'No se ha podido finalizar el contrato',
    );
  }

  Future<void> _cambiarPlaza() async {
    final plazaId = await showDialog<int>(
      context: context,
      builder: (_) => _DialogoCambioPlaza(
        contrato: _contrato,
        aparcamiento: widget.aparcamiento,
      ),
    );

    if (plazaId == null || !mounted) return;

    await _ejecutar(
      () => api.cambiarPlazaContrato(_contrato.id, plazaId),
      exito: 'Contrato cambiado de plaza',
      tituloError: 'No se ha podido cambiar de plaza',
    );
  }

  // Lanza la acción, muestra el contrato actualizado o el error en un diálogo
  Future<void> _ejecutar(
    Future<Contrato> Function() accion, {
    required String exito,
    required String tituloError,
  }) async {
    setState(() => _ocupado = true);

    try {
      final actualizado = await accion();
      if (!mounted) return;
      setState(() {
        _contrato = actualizado;
        _cambios = api.obtenerCambiosPlaza(actualizado.id);
      });
      mostrarAviso(context, exito);
    } catch (e) {
      if (mounted) {
        await mostrarErrorEnDialogo(context, e, titulo: tituloError);
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final contrato = _contrato;
    final fechaFin = contrato.fechaFin;

    return Scaffold(
      appBar: AppBar(title: Text('Contrato de ${contrato.titular}')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: EtiquetaEstado(
                  texto: textoEstadoContrato(contrato.estado),
                  color: colorEstadoContrato(contrato.estado),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _dato('Titular', contrato.titular),
                      _dato(
                        'Plaza',
                        '${contrato.plaza} · ${contrato.planta} · '
                            '${contrato.aparcamiento}',
                      ),
                      _dato(
                        'Vehículo',
                        '${contrato.vehiculo} · ocupa ${contrato.ocupacion} '
                            '${contrato.ocupacion == 1 ? 'media plaza' : 'medias plazas'}',
                      ),
                      _dato(
                        'Periodicidad',
                        textoPeriodicidad(contrato.periodicidad),
                      ),
                      _dato(
                        'Precio mensual',
                        formatearImporte(contrato.precioMensual),
                      ),
                      _dato('Entrada', formatearFecha(contrato.fechaInicio)),
                      if (fechaFin != null)
                        _dato('Baja', formatearFecha(fechaFin)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Histórico de plazas',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              HistoricoPlazas(cambios: _cambios),
              if (contrato.activo) ...[
                const SizedBox(height: 24),
                FilledButton.tonalIcon(
                  onPressed: _ocupado ? null : _cambiarPlaza,
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('Cambiar de plaza'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _ocupado ? null : _finalizar,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  icon: const Icon(Icons.event_busy),
                  label: const Text('Finalizar o rescindir'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _dato(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              etiqueta,
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          Expanded(child: Text(valor)),
        ],
      ),
    );
  }
}

// Tipo de baja y fecha. Devuelve (estado, fechaFin), o null si se cancela.
class _DialogoFinalizar extends StatefulWidget {
  final Contrato contrato;

  const _DialogoFinalizar({required this.contrato});

  @override
  State<_DialogoFinalizar> createState() => _DialogoFinalizarState();
}

class _DialogoFinalizarState extends State<_DialogoFinalizar> {
  String _estado = 'FINALIZADO';

  // Hoy, salvo que el contrato empiece más tarde
  late DateTime _fechaFin = DateTime.now().isBefore(widget.contrato.fechaInicio)
      ? widget.contrato.fechaInicio
      : DateTime.now();

  Future<void> _elegirFecha() async {
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fechaFin,
      // El backend no admite una baja anterior a la entrada
      firstDate: widget.contrato.fechaInicio,
      lastDate: DateTime(2035, 12, 31),
      helpText: 'Fecha de baja',
    );

    if (elegida != null) setState(() => _fechaFin = elegida);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Finalizar o rescindir'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'FINALIZADO', label: Text('Finalizar')),
              ButtonSegment(value: 'RESCINDIDO', label: Text('Rescindir')),
            ],
            selected: {_estado},
            onSelectionChanged: (seleccion) =>
                setState(() => _estado = seleccion.first),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _elegirFecha,
            borderRadius: BorderRadius.circular(4),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Fecha de baja',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_today),
              ),
              child: Text(formatearFecha(_fechaFin)),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'El cambio es inmediato y la plaza queda libre. Lo ya pagado no '
            'se devuelve.',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop((_estado, _fechaFin)),
          child: Text(_estado == 'FINALIZADO' ? 'Finalizar' : 'Rescindir'),
        ),
      ],
    );
  }
}

// Elegir la plaza nueva. Devuelve su id, o null si se cancela.
class _DialogoCambioPlaza extends StatefulWidget {
  final Contrato contrato;
  final Aparcamiento aparcamiento;

  const _DialogoCambioPlaza({
    required this.contrato,
    required this.aparcamiento,
  });

  @override
  State<_DialogoCambioPlaza> createState() => _DialogoCambioPlazaState();
}

class _DialogoCambioPlazaState extends State<_DialogoCambioPlaza> {
  late Future<List<Plaza>> _plazas = _cargar();
  int? _plazaId;

  Future<List<Plaza>> _cargar() {
    return api.obtenerPlazas(aparcamientoId: widget.aparcamiento.id);
  }

  // ContratoRespuesta no trae el id de la plaza: la actual se reconoce por
  // planta y número, que juntos son únicos dentro del aparcamiento
  bool _esLaActual(Plaza plaza) {
    return plaza.planta == widget.contrato.planta &&
        plaza.numero == widget.contrato.plaza;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cambiar de plaza'),
      // Sin ancho mínimo: en un móvil de 360 px el diálogo solo deja unos 230
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: FutureBuilder<List<Plaza>>(
          future: _plazas,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 80,
                child: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.hasError) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mensajeDeError(snapshot.error)),
                  TextButton(
                    onPressed: () => setState(() {
                      _plazas = _cargar();
                    }),
                    child: const Text('Reintentar'),
                  ),
                ],
              );
            }

            final plazas = snapshot.data!;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ahora está en ${widget.contrato.plaza} '
                  '(${widget.contrato.planta}).',
                ),
                const SizedBox(height: 16),
                SelectorPlaza(
                  etiqueta: 'Plaza nueva',
                  plazas: plazas.where((plaza) => !_esLaActual(plaza)).toList(),
                  valor: _plazaId,
                  alCambiar: (id) => setState(() => _plazaId = id),
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _plazaId == null
              ? null
              : () => Navigator.of(context).pop(_plazaId),
          child: const Text('Cambiar'),
        ),
      ],
    );
  }
}
