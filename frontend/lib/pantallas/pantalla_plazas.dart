import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../modelos/plaza.dart';
import '../servicios/api_servicio.dart';
import 'comunes/estados.dart';
import 'comunes/mensajes.dart';
import 'comunes/vista_error.dart';

// Sección Plazas del inicio del gestor: las plazas del aparcamiento elegido,
// agrupadas por planta, con su situación (RF-16) y el cambio de estado (RF-15).
// No lleva barra superior propia: la pone la pantalla de inicio.
class PantallaPlazas extends StatefulWidget {
  // El aparcamiento con el que trabaja, que le pasa el inicio del gestor
  final Aparcamiento aparcamiento;

  const PantallaPlazas({super.key, required this.aparcamiento});

  @override
  State<PantallaPlazas> createState() => _PantallaPlazasState();
}

// Filtros por situación: null es «Todas»
const _filtros = <(String?, String)>[
  (null, 'Todas'),
  ('LIBRE', 'Libres'),
  ('PARCIAL', 'Parciales'),
  ('COMPLETA', 'Completas'),
  ('FUERA_DE_SERVICIO', 'Fuera de servicio'),
];

class _PantallaPlazasState extends State<PantallaPlazas> {
  late Future<List<Plaza>> _plazas = _cargar();
  String? _filtro;

  Future<List<Plaza>> _cargar() {
    return api.obtenerPlazas(aparcamientoId: widget.aparcamiento.id);
  }

  // Lo usa también el RefreshIndicator, que espera a que termine la carga.
  // Si falla, el error lo muestra el FutureBuilder: aquí no se relanza.
  Future<void> _recargar() async {
    final nuevas = _cargar();
    // Con llaves: con una flecha, la asignación devolvería el Future y
    // setState lo rechaza (no puede recibir trabajo asíncrono)
    setState(() {
      _plazas = nuevas;
    });
    await nuevas.then((_) {}, onError: (_) {});
  }

  Future<void> _abrirPlaza(Plaza plaza) async {
    final cambiada = await showModalBottomSheet<Plaza>(
      context: context,
      showDragHandle: true,
      builder: (_) => _HojaPlaza(plaza: plaza),
    );

    if (cambiada == null || !mounted) return;

    _recargar();
    mostrarAviso(
      context,
      cambiada.disponible
          ? 'La plaza ${cambiada.numero} vuelve a estar disponible'
          : 'La plaza ${cambiada.numero} está fuera de servicio',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _cabecera(),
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

              return Column(
                children: [
                  _chipsFiltro(plazas),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _recargar,
                      child: _lista(plazas),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  // Nombre del aparcamiento y botón de recargar: en escritorio, con ratón,
  // tirar hacia abajo no funciona y hace falta el botón
  Widget _cabecera() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Expanded(child: Text(widget.aparcamiento.nombre)),
          IconButton(
            onPressed: _recargar,
            icon: const Icon(Icons.refresh),
            tooltip: 'Recargar',
          ),
        ],
      ),
    );
  }

  Widget _chipsFiltro(List<Plaza> plazas) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          for (final (situacion, texto) in _filtros)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('$texto (${_contar(plazas, situacion)})'),
                selected: _filtro == situacion,
                onSelected: (_) => setState(() => _filtro = situacion),
              ),
            ),
        ],
      ),
    );
  }

  int _contar(List<Plaza> plazas, String? situacion) {
    if (situacion == null) return plazas.length;
    return plazas.where((plaza) => plaza.situacion == situacion).length;
  }

  Widget _lista(List<Plaza> plazas) {
    final filtradas = _filtro == null
        ? plazas
        : plazas.where((plaza) => plaza.situacion == _filtro).toList();

    // Scroll siempre activo: así se puede tirar hacia abajo aunque esté vacía
    if (filtradas.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              plazas.isEmpty
                  ? 'Este aparcamiento no tiene plazas registradas'
                  : 'No hay plazas con esa situación',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      );
    }

    // El backend devuelve las plazas ordenadas por el nivel de su planta y por
    // número: agrupando en el orden de llegada, las plantas salen por nivel
    final porPlanta = <String, List<Plaza>>{};
    for (final plaza in filtradas) {
      porPlanta.putIfAbsent(plaza.planta, () => []).add(plaza);
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        for (final MapEntry(key: planta, value: plazasDePlanta)
            in porPlanta.entries) ...[
          _cabeceraPlanta(planta, plazasDePlanta.length),
          for (final plaza in plazasDePlanta) _filaPlaza(plaza),
        ],
      ],
    );
  }

  Widget _cabeceraPlanta(String planta, int cantidad) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        '$planta · $cantidad ${cantidad == 1 ? 'plaza' : 'plazas'}',
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }

  Widget _filaPlaza(Plaza plaza) {
    final color = colorSituacion(plaza.situacion);

    return ListTile(
      onTap: () => _abrirPlaza(plaza),
      leading: Icon(
        plaza.admiteCoche ? Icons.directions_car : Icons.two_wheeler,
        color: color,
      ),
      title: Text(plaza.numero),
      subtitle: Text(
        '${plaza.mediasOcupadas}/${plaza.capacidad} medias plazas',
      ),
      trailing: EtiquetaEstado(
        texto: textoSituacion(plaza.situacion),
        color: color,
      ),
    );
  }
}

// Hoja inferior con los datos de una plaza y el cambio de estado.
// Si el cambio sale bien, se cierra devolviendo la plaza actualizada.
class _HojaPlaza extends StatefulWidget {
  final Plaza plaza;

  const _HojaPlaza({required this.plaza});

  @override
  State<_HojaPlaza> createState() => _HojaPlazaState();
}

class _HojaPlazaState extends State<_HojaPlaza> {
  bool _enviando = false;

  // El error se muestra dentro de la hoja: un SnackBar quedaría tapado por ella
  String? _error;

  Future<void> _cambiarEstado() async {
    final plaza = widget.plaza;
    final sacarDeServicio = plaza.disponible;

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: Text(
          sacarDeServicio
              ? '¿Poner fuera de servicio la plaza ${plaza.numero}?'
              : '¿Volver a poner disponible la plaza ${plaza.numero}?',
        ),
        content: Text(
          sacarDeServicio
              ? 'Mientras esté fuera de servicio no se le podrán asignar contratos.'
              : 'Se le podrán volver a asignar contratos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmado != true || !mounted) return;

    setState(() {
      _enviando = true;
      _error = null;
    });

    try {
      final actualizada = await api.cambiarEstadoPlaza(
        plaza.id,
        sacarDeServicio ? 'FUERA_DE_SERVICIO' : 'DISPONIBLE',
      );

      if (!mounted) return;
      Navigator.of(context).pop(actualizada);
    } catch (e) {
      // Por ejemplo, el 409 de una plaza con contratos activos
      if (mounted) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plaza = widget.plaza;
    final textos = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Plaza ${plaza.numero}',
                    style: textos.titleLarge,
                  ),
                ),
                EtiquetaEstado(
                  texto: textoSituacion(plaza.situacion),
                  color: colorSituacion(plaza.situacion),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _dato('Planta', plaza.planta),
            _dato('Capacidad', '${plaza.capacidad} medias plazas'),
            _dato('Admite coche', plaza.admiteCoche ? 'Sí' : 'No, solo motos'),
            _dato(
              'Ocupación',
              '${plaza.mediasOcupadas}/${plaza.capacidad} medias plazas',
            ),
            _dato(
              'Estado',
              plaza.disponible ? 'Disponible' : 'Fuera de servicio',
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.tonalIcon(
              onPressed: _enviando ? null : _cambiarEstado,
              icon: _enviando
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(plaza.disponible ? Icons.block : Icons.check_circle),
              label: Text(
                plaza.disponible
                    ? 'Poner fuera de servicio'
                    : 'Volver a disponible',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dato(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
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
