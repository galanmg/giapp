import 'package:flutter/material.dart';

import '../modelos/recibo.dart';
import '../servicios/api_servicio.dart';
import '../servicios/formato.dart';
import 'comunes/estados.dart';
import 'comunes/mensajes.dart';
import 'comunes/vista_error.dart';

// Sección Recibos del inicio del gestor: los recibos del aparcamiento elegido
// (RF-34), el registro de pagos (RF-32), los ingresos (RF-35) y la generación
// a mano (RF-28, RF-33).
//
// Ingresos y generación los calcula el backend sobre TODOS los aparcamientos
// del gestor (no admiten filtrar por uno), y así se indica en pantalla.
class PantallaRecibos extends StatefulWidget {
  const PantallaRecibos({super.key});

  @override
  State<PantallaRecibos> createState() => _PantallaRecibosState();
}

// Filtros por estado: null es «Todos». El filtro lo aplica el backend.
const _filtros = <(String?, String)>[
  ('PENDIENTE', 'Pendientes'),
  ('IMPAGADO', 'Impagados'),
  ('PAGADO', 'Pagados'),
  (null, 'Todos'),
];

class _PantallaRecibosState extends State<PantallaRecibos> {
  String? _estado = 'PENDIENTE';
  late Future<List<Recibo>> _recibos = _cargarRecibos();

  // Por defecto, el mes actual completo
  late DateTimeRange _rango = _mesActual();
  late Future<Ingresos> _ingresos = _cargarIngresos();

  bool _generando = false;

  static DateTimeRange _mesActual() {
    final hoy = DateTime.now();
    return DateTimeRange(
      start: DateTime(hoy.year, hoy.month, 1),
      // El día 0 del mes siguiente es el último de este
      end: DateTime(hoy.year, hoy.month + 1, 0),
    );
  }

  Future<List<Recibo>> _cargarRecibos() {
    return api.obtenerRecibos(
      aparcamientoId: api.aparcamientoActual!.id,
      estado: _estado,
    );
  }

  Future<Ingresos> _cargarIngresos() {
    return api.obtenerIngresos(desde: _rango.start, hasta: _rango.end);
  }

  Future<void> _recargar() async {
    final recibos = _cargarRecibos();
    final ingresos = _cargarIngresos();

    setState(() {
      _recibos = recibos;
      _ingresos = ingresos;
    });

    await recibos.then((_) {}, onError: (_) {});
  }

  void _filtrar(String? estado) {
    _estado = estado;
    _recargar();
  }

  Future<void> _cambiarRango() async {
    final elegido = await showDateRangePicker(
      context: context,
      initialDateRange: _rango,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035, 12, 31),
      helpText: 'Fechas de pago',
    );

    if (elegido == null) return;

    setState(() {
      _rango = elegido;
      _ingresos = _cargarIngresos();
    });
  }

  Future<void> _generar() async {
    setState(() => _generando = true);

    try {
      final resultado = await api.generarRecibos();
      if (!mounted) return;

      _recargar();
      mostrarAviso(
        context,
        'En todos tus aparcamientos: ${resultado.recibosCreados} recibos '
        'creados y ${resultado.recibosMarcadosImpagados} marcados como '
        'impagados',
      );
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _generando = false);
    }
  }

  Future<void> _registrarPago(Recibo recibo) async {
    final pago = await showDialog<(String, DateTime)>(
      context: context,
      builder: (_) => _DialogoPago(recibo: recibo),
    );

    if (pago == null || !mounted) return;
    final (formaPago, fechaPago) = pago;

    try {
      await api.pagarRecibo(
        recibo.id,
        fechaPago: fechaPago,
        formaPago: formaPago,
      );
      if (!mounted) return;

      _recargar();
      mostrarAviso(
        context,
        'Pago de ${formatearImporte(recibo.importeTotal)} registrado '
        '(${textoFormaPago(formaPago)})',
      );
    } catch (e) {
      // 409 si ya estaba pagado
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _cabecera(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _recargar,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [_tarjetaIngresos(), _chipsFiltro(), _listaRecibos()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _cabecera() {
    return Container(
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
          const SizedBox(width: 4),
          FilledButton.tonalIcon(
            onPressed: _generando ? null : _generar,
            icon: _generando
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.playlist_add),
            label: const Text('Generar recibos'),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaIngresos() {
    final textos = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<Ingresos>(
          future: _ingresos,
          builder: (context, snapshot) {
            final rango =
                '${formatearFecha(_rango.start)} – ${formatearFecha(_rango.end)}';

            final Widget cifras;
            if (snapshot.connectionState == ConnectionState.waiting) {
              cifras = const LinearProgressIndicator();
            } else if (snapshot.hasError) {
              cifras = Text(
                mensajeDeError(snapshot.error),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              );
            } else {
              final ingresos = snapshot.data!;
              cifras = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatearImporte(ingresos.total),
                    style: textos.headlineMedium,
                  ),
                  Text(
                    '${ingresos.numeroRecibos} '
                    '${ingresos.numeroRecibos == 1 ? 'recibo cobrado' : 'recibos cobrados'}',
                  ),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ingresos de todos tus aparcamientos',
                        style: textos.titleMedium,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _cambiarRango,
                      icon: const Icon(Icons.date_range),
                      label: const Text('Cambiar fechas'),
                    ),
                  ],
                ),
                Text(
                  'Pagos del $rango',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                const SizedBox(height: 12),
                cifras,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _chipsFiltro() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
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
        ],
      ),
    );
  }

  Widget _listaRecibos() {
    return FutureBuilder<List<Recibo>>(
      future: _recibos,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return VistaError(error: snapshot.error, alReintentar: _recargar);
        }

        final recibos = snapshot.data ?? [];

        if (recibos.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'No hay recibos con ese estado',
              textAlign: TextAlign.center,
            ),
          );
        }

        return Column(
          children: [for (final recibo in recibos) _tarjetaRecibo(recibo)],
        );
      },
    );
  }

  Widget _tarjetaRecibo(Recibo recibo) {
    final gris = TextStyle(color: Theme.of(context).colorScheme.outline);
    final fechaPago = recibo.fechaPago;
    final formaPago = recibo.formaPago;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${recibo.titular} · plaza ${recibo.plaza}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                EtiquetaEstado(
                  texto: textoEstadoRecibo(recibo.estado),
                  color: colorEstadoRecibo(recibo.estado),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${formatearFecha(recibo.periodoInicio)} – '
              '${formatearFecha(recibo.periodoFin)} · ${recibo.numeroMeses} '
              '${recibo.numeroMeses == 1 ? 'mes' : 'meses'} · '
              '${formatearImporte(recibo.importeTotal)}',
            ),
            Text(
              fechaPago != null && formaPago != null
                  ? 'Pagado el ${formatearFecha(fechaPago)} · '
                        '${textoFormaPago(formaPago)}'
                  : 'Vence el ${formatearFecha(recibo.fechaVencimiento)}',
              style: gris,
            ),
            if (recibo.sePuedePagar)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: () => _registrarPago(recibo),
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Registrar pago'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Forma y fecha del pago. Devuelve (formaPago, fechaPago), o null si se cancela.
class _DialogoPago extends StatefulWidget {
  final Recibo recibo;

  const _DialogoPago({required this.recibo});

  @override
  State<_DialogoPago> createState() => _DialogoPagoState();
}

class _DialogoPagoState extends State<_DialogoPago> {
  String _formaPago = 'EFECTIVO';
  DateTime _fechaPago = DateTime.now();

  Future<void> _elegirFecha() async {
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fechaPago,
      firstDate: DateTime(2020),
      // El backend no admite una fecha de pago futura (@PastOrPresent)
      lastDate: DateTime.now(),
      helpText: 'Fecha de pago',
    );

    if (elegida != null) setState(() => _fechaPago = elegida);
  }

  @override
  Widget build(BuildContext context) {
    final recibo = widget.recibo;

    return AlertDialog(
      title: const Text('Registrar pago'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${recibo.titular} · ${formatearImporte(recibo.importeTotal)}'),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'EFECTIVO',
                label: Text('Efectivo'),
                icon: Icon(Icons.payments_outlined),
              ),
              ButtonSegment(
                value: 'TRANSFERENCIA_BIZUM',
                label: Text('Transferencia / Bizum'),
                icon: Icon(Icons.account_balance_outlined),
              ),
            ],
            selected: {_formaPago},
            onSelectionChanged: (seleccion) =>
                setState(() => _formaPago = seleccion.first),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _elegirFecha,
            borderRadius: BorderRadius.circular(4),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Fecha de pago',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_today),
              ),
              child: Text(formatearFecha(_fechaPago)),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop((_formaPago, _fechaPago)),
          child: const Text('Registrar'),
        ),
      ],
    );
  }
}
