import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../modelos/planta.dart';
import '../modelos/plaza.dart';
import '../servicios/api_servicio.dart';
import 'comunes/confirmar.dart';
import 'comunes/estados.dart';
import 'comunes/mensajes.dart';
import 'comunes/vista_error.dart';
import 'dialogos_plaza.dart';

// Sección Plazas del inicio del gestor: las plazas del aparcamiento elegido,
// agrupadas por planta, con su situación (RF-16), el cambio de estado (RF-15),
// el alta de una plaza o de varias en lote (RF-13, RF-14), su modificación y
// su borrado. No lleva barra superior propia: la pone la pantalla de inicio.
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

  // Mientras se cargan las plantas para un diálogo o se borra una plaza, los
  // botones que lanzan peticiones se desactivan
  bool _ocupado = false;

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

  // La hoja devuelve la plaza si ha cambiado de estado, o la acción que se ha
  // pedido desde ella
  Future<void> _abrirPlaza(Plaza plaza) async {
    final resultado = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      // Sin esto, la hoja no pasa de 9/16 de la pantalla y en un móvil sus
      // botones no caben
      isScrollControlled: true,
      builder: (_) => _HojaPlaza(plaza: plaza),
    );

    if (!mounted) return;

    switch (resultado) {
      case _AccionPlaza.modificar:
        await _modificar(plaza);
      case _AccionPlaza.eliminar:
        await _eliminar(plaza);
      case Plaza cambiada:
        _avisarCambioDeEstado(cambiada);
    }
  }

  void _avisarCambioDeEstado(Plaza cambiada) {
    _recargar();
    mostrarAviso(
      context,
      cambiada.disponible
          ? 'La plaza ${cambiada.numero} vuelve a estar disponible'
          : 'La plaza ${cambiada.numero} está fuera de servicio',
    );
  }

  // Las plantas del aparcamiento, para los diálogos. Si no hay ninguna o no se
  // pueden cargar, lo avisa y devuelve null.
  Future<List<Planta>?> _plantas() async {
    setState(() => _ocupado = true);

    try {
      final plantas = await api.obtenerPlantas(
        aparcamientoId: widget.aparcamiento.id,
      );
      if (!mounted) return null;

      if (plantas.isEmpty) {
        mostrarAviso(
          context,
          'Este aparcamiento no tiene plantas. Créalas antes en la sección '
          'Aparcamiento',
        );
        return null;
      }

      return plantas;
    } catch (e) {
      if (mounted) mostrarError(context, e);
      return null;
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _nuevaPlaza() async {
    final enLote = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (contexto) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_box_outlined),
              title: const Text('Una plaza'),
              onTap: () => Navigator.of(contexto).pop(false),
            ),
            ListTile(
              leading: const Icon(Icons.library_add_outlined),
              title: const Text('Varias plazas en lote'),
              subtitle: const Text('Numeradas seguidas, con un prefijo'),
              onTap: () => Navigator.of(contexto).pop(true),
            ),
          ],
        ),
      ),
    );

    if (enLote == null || !mounted) return;

    final plantas = await _plantas();
    if (plantas == null || !mounted) return;

    if (enLote) {
      final creadas = await mostrarDialogoLote(context, plantas: plantas);
      if (creadas == null || !mounted) return;
      _recargar();
      mostrarAviso(
        context,
        creadas.length == 1
            ? 'Plaza ${creadas.first.numero} creada'
            : '${creadas.length} plazas creadas: de ${creadas.first.numero} '
                  'a ${creadas.last.numero}',
      );
    } else {
      final creada = await mostrarDialogoPlaza(context, plantas: plantas);
      if (creada == null || !mounted) return;
      _recargar();
      mostrarAviso(context, 'Plaza ${creada.numero} creada');
    }
  }

  Future<void> _modificar(Plaza plaza) async {
    final plantas = await _plantas();
    if (plantas == null || !mounted) return;

    final guardada = await mostrarDialogoPlaza(
      context,
      plantas: plantas,
      plaza: plaza,
    );
    if (guardada == null || !mounted) return;

    _recargar();
    mostrarAviso(context, 'Plaza ${guardada.numero} modificada');
  }

  Future<void> _eliminar(Plaza plaza) async {
    final confirmado = await confirmar(
      context,
      titulo: '¿Eliminar la plaza ${plaza.numero}?',
      texto:
          'Solo se puede eliminar si nunca ha tenido contratos. Si los ha '
          'tenido, ponla fuera de servicio.',
      textoConfirmar: 'Eliminar',
    );

    if (!confirmado || !mounted) return;
    setState(() => _ocupado = true);

    try {
      await api.eliminarPlaza(plaza.id);
      if (!mounted) return;
      _recargar();
      mostrarAviso(context, 'Plaza ${plaza.numero} eliminada');
    } catch (e) {
      if (mounted) {
        await mostrarErrorEnDialogo(
          context,
          e,
          titulo: 'No se ha podido eliminar la plaza',
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold propio solo para el botón flotante
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ocupado ? null : _nuevaPlaza,
        icon: const Icon(Icons.add),
        label: const Text('Nueva plaza'),
      ),
      body: Column(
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
      ),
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
          // Como mucho dos líneas: en un móvil, al lado de los botones, un nombre
          // largo se partía en decenas de líneas y desbordaba la sección
          Expanded(
            child: Text(
              widget.aparcamiento.nombre,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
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
                  ? 'Este aparcamiento no tiene plazas registradas. Créalas '
                        'con el botón «Nueva plaza»'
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
      // Hueco abajo para que el botón flotante no tape la última plaza
      padding: const EdgeInsets.only(bottom: 88),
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

// Lo que se puede pedir desde la hoja de una plaza, además de cambiar su estado
enum _AccionPlaza { modificar, eliminar }

// Hoja inferior con los datos de una plaza y el cambio de estado. Si el cambio
// sale bien, se cierra devolviendo la plaza actualizada. Modificar y eliminar
// los hace la sección: la hoja se cierra devolviendo la acción pedida.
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
      // Con scroll por si la pantalla es tan baja que la hoja no cabe entera
      child: SingleChildScrollView(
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
            const SizedBox(height: 8),
            // Wrap: en un móvil estrecho, los botones bajan de línea
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: _enviando
                      ? null
                      : () => Navigator.of(context).pop(_AccionPlaza.modificar),
                  icon: const Icon(Icons.edit),
                  label: const Text('Modificar'),
                ),
                TextButton.icon(
                  onPressed: _enviando
                      ? null
                      : () => Navigator.of(context).pop(_AccionPlaza.eliminar),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Eliminar'),
                ),
              ],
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
