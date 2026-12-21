import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../modelos/planta.dart';
import '../modelos/promocion.dart';
import '../modelos/tarifa.dart';
import '../servicios/api_servicio.dart';
import '../servicios/formato.dart';
import '../tema.dart';
import 'comunes/confirmar.dart';
import 'comunes/dialogo_aparcamiento.dart';
import 'comunes/envio_formulario.dart';
import 'comunes/estados.dart';
import 'comunes/formularios.dart';
import 'comunes/mensajes.dart';
import 'comunes/vista_error.dart';

// Sección Aparcamiento del inicio del gestor: los datos del aparcamiento
// elegido (RF-10, RF-11), sus plantas (RF-12), sus tarifas (RF-17) y sus
// promociones (RF-18, RF-19).
class PantallaAparcamiento extends StatefulWidget {
  // El aparcamiento con el que trabaja, que le pasa el inicio del gestor
  final Aparcamiento aparcamiento;

  // Avisa al inicio de que la lista de aparcamientos ha cambiado, para que la
  // vuelva a pedir. Si se pasa un aparcamiento, se elige ese (el recién creado).
  final void Function(Aparcamiento? elegir) alCambiarAparcamientos;

  const PantallaAparcamiento({
    super.key,
    required this.aparcamiento,
    required this.alCambiarAparcamientos,
  });

  @override
  State<PantallaAparcamiento> createState() => _PantallaAparcamientoState();
}

class _PantallaAparcamientoState extends State<PantallaAparcamiento> {
  late Future<List<Planta>> _plantas = _cargarPlantas();
  late Future<List<Tarifa>> _tarifas = _cargarTarifas();
  late Future<List<Promocion>> _promociones = _cargarPromociones();

  // Mientras se borra algo, los botones de borrar y modificar se desactivan
  bool _ocupado = false;

  Future<List<Planta>> _cargarPlantas() {
    return api.obtenerPlantas(aparcamientoId: widget.aparcamiento.id);
  }

  Future<void> _recargarPlantas() async {
    final nuevas = _cargarPlantas();
    setState(() {
      _plantas = nuevas;
    });
    await nuevas.then((_) {}, onError: (_) {});
  }

  Future<List<Tarifa>> _cargarTarifas() {
    return api.obtenerTarifas(aparcamientoId: widget.aparcamiento.id);
  }

  Future<void> _recargarTarifas() async {
    final nuevas = _cargarTarifas();
    setState(() {
      _tarifas = nuevas;
    });
    await nuevas.then((_) {}, onError: (_) {});
  }

  Future<List<Promocion>> _cargarPromociones() {
    return api.obtenerPromociones(aparcamientoId: widget.aparcamiento.id);
  }

  Future<void> _recargarPromociones() async {
    final nuevas = _cargarPromociones();
    setState(() {
      _promociones = nuevas;
    });
    await nuevas.then((_) {}, onError: (_) {});
  }

  // Para tirar hacia abajo: recarga los tres apartados
  Future<void> _recargarTodo() async {
    await Future.wait([
      _recargarPlantas(),
      _recargarTarifas(),
      _recargarPromociones(),
    ]);
  }

  // ---- Aparcamiento ----

  Future<void> _modificar() async {
    final guardado = await mostrarDialogoAparcamiento(
      context,
      aparcamiento: widget.aparcamiento,
    );

    if (guardado == null || !mounted) return;
    widget.alCambiarAparcamientos(null);
    mostrarAviso(context, 'Aparcamiento modificado');
  }

  Future<void> _nuevo() async {
    final creado = await mostrarDialogoAparcamiento(context);

    if (creado == null || !mounted) return;
    widget.alCambiarAparcamientos(creado);
    mostrarAviso(
      context,
      'Aparcamiento ${creado.nombre} creado. Ahora trabajas con él',
    );
  }

  Future<void> _eliminar() async {
    final aparcamiento = widget.aparcamiento;

    final confirmado = await confirmar(
      context,
      titulo: '¿Eliminar el aparcamiento ${aparcamiento.nombre}?',
      texto:
          'Solo se puede eliminar si está vacío: sin plantas, clientes, '
          'tarifas ni promociones.',
      textoConfirmar: 'Eliminar',
    );

    if (!confirmado || !mounted) return;
    setState(() => _ocupado = true);

    try {
      await api.eliminarAparcamiento(aparcamiento.id);
      if (!mounted) return;
      widget.alCambiarAparcamientos(null);
      mostrarAviso(context, 'Aparcamiento ${aparcamiento.nombre} eliminado');
    } catch (e) {
      if (mounted) {
        await mostrarErrorEnDialogo(
          context,
          e,
          titulo: 'No se ha podido eliminar el aparcamiento',
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  // ---- Plantas ----

  Future<void> _abrirDialogoPlanta([Planta? planta]) async {
    final guardada = await showDialog<Planta>(
      context: context,
      builder: (_) => _DialogoPlanta(
        aparcamientoId: widget.aparcamiento.id,
        planta: planta,
      ),
    );

    if (guardada == null || !mounted) return;
    _recargarPlantas();
    mostrarAviso(
      context,
      planta == null
          ? 'Planta ${guardada.identificador} creada'
          : 'Planta ${guardada.identificador} modificada',
    );
  }

  Future<void> _eliminarPlanta(Planta planta) async {
    final confirmado = await confirmar(
      context,
      titulo: '¿Eliminar la planta ${planta.identificador}?',
      texto: 'Solo se puede eliminar si no tiene plazas.',
      textoConfirmar: 'Eliminar',
    );

    if (!confirmado || !mounted) return;
    setState(() => _ocupado = true);

    try {
      await api.eliminarPlanta(planta.id);
      if (!mounted) return;
      _recargarPlantas();
      mostrarAviso(context, 'Planta ${planta.identificador} eliminada');
    } catch (e) {
      if (mounted) {
        await mostrarErrorEnDialogo(
          context,
          e,
          titulo: 'No se ha podido eliminar la planta',
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  // ---- Tarifas ----

  Future<void> _nuevaTarifa() async {
    final creada = await showDialog<Tarifa>(
      context: context,
      builder: (_) => _DialogoTarifa(aparcamientoId: widget.aparcamiento.id),
    );

    if (creada == null || !mounted) return;
    _recargarTarifas();
    mostrarAviso(
      context,
      'Tarifa de ${_textoTipo(creada.tipoVehiculo).toLowerCase()} creada: '
      '${formatearImporte(creada.precioMensual)} al mes desde el '
      '${formatearFecha(creada.vigenteDesde)}',
    );
  }

  // ---- Promociones ----

  Future<void> _abrirDialogoPromocion([Promocion? promocion]) async {
    final guardada = await showDialog<Promocion>(
      context: context,
      builder: (_) => _DialogoPromocion(
        aparcamientoId: widget.aparcamiento.id,
        promocion: promocion,
      ),
    );

    if (guardada == null || !mounted) return;
    _recargarPromociones();
    mostrarAviso(
      context,
      promocion == null
          ? 'Promoción ${guardada.codigo} creada'
          : 'Promoción ${guardada.codigo} modificada',
    );
  }

  Future<void> _cambiarActiva(Promocion promocion, bool activa) async {
    setState(() => _ocupado = true);

    try {
      await api.cambiarActivaPromocion(promocion.id, activa);
      if (!mounted) return;
      _recargarPromociones();
      mostrarAviso(
        context,
        activa
            ? 'Promoción ${promocion.codigo} activada'
            : 'Promoción ${promocion.codigo} desactivada',
      );
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _eliminarPromocion(Promocion promocion) async {
    final confirmado = await confirmar(
      context,
      titulo: '¿Eliminar la promoción ${promocion.codigo}?',
      texto:
          'Los contratos que ya la usaron conservan su precio con el '
          'descuento. Si solo quieres dejar de ofrecerla, desactívala.',
      textoConfirmar: 'Eliminar',
    );

    if (!confirmado || !mounted) return;
    setState(() => _ocupado = true);

    try {
      await api.eliminarPromocion(promocion.id);
      if (!mounted) return;
      _recargarPromociones();
      mostrarAviso(context, 'Promoción ${promocion.codigo} eliminada');
    } catch (e) {
      if (mounted) {
        await mostrarErrorEnDialogo(
          context,
          e,
          titulo: 'No se ha podido eliminar la promoción',
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _recargarTodo,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _tarjetaDatos(),
                  const SizedBox(height: 24),
                  _tituloApartado(
                    'Plantas',
                    textoBoton: 'Añadir planta',
                    alPulsar: () => _abrirDialogoPlanta(),
                  ),
                  _listaPlantas(),
                  const SizedBox(height: 24),
                  _tituloApartado(
                    'Tarifas',
                    textoBoton: 'Nueva tarifa',
                    alPulsar: _nuevaTarifa,
                  ),
                  _listaTarifas(),
                  const SizedBox(height: 24),
                  _tituloApartado(
                    'Promociones',
                    textoBoton: 'Nueva promoción',
                    alPulsar: () => _abrirDialogoPromocion(),
                  ),
                  _listaPromociones(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaDatos() {
    final aparcamiento = widget.aparcamiento;
    final textos = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(aparcamiento.nombre, style: textos.titleLarge),
            const SizedBox(height: 4),
            Text('${aparcamiento.direccion} · ${aparcamiento.ciudad}'),
            const SizedBox(height: 12),
            // Wrap: en un móvil estrecho, los botones bajan de línea
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _ocupado ? null : _modificar,
                  icon: const Icon(Icons.edit),
                  label: const Text('Modificar'),
                ),
                OutlinedButton.icon(
                  onPressed: _ocupado ? null : _eliminar,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Eliminar'),
                ),
                TextButton.icon(
                  onPressed: _ocupado ? null : _nuevo,
                  icon: const Icon(Icons.add_business),
                  label: const Text('Nuevo aparcamiento'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tituloApartado(
    String titulo, {
    required String textoBoton,
    required VoidCallback alPulsar,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          TextButton.icon(
            onPressed: alPulsar,
            icon: const Icon(Icons.add),
            label: Text(textoBoton),
          ),
        ],
      ),
    );
  }

  // Carga, error con reintentar y texto si está vacío, comunes a los tres
  // apartados. Las filas van dentro de una tarjeta.
  Widget _bloque<T>({
    required Future<List<T>> futuro,
    required Future<void> Function() reintentar,
    required String vacio,
    required List<Widget> Function(List<T> elementos) filas,
  }) {
    return FutureBuilder<List<T>>(
      future: futuro,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return VistaError(error: snapshot.error, alReintentar: reintentar);
        }

        final elementos = snapshot.data ?? [];

        if (elementos.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text(vacio, textAlign: TextAlign.center),
          );
        }

        return Card(child: Column(children: filas(elementos)));
      },
    );
  }

  Widget _listaPlantas() {
    return _bloque<Planta>(
      futuro: _plantas,
      reintentar: _recargarPlantas,
      vacio:
          'Este aparcamiento todavía no tiene plantas. Añade una para poder '
          'crear sus plazas.',
      filas: (plantas) => [
        for (final planta in plantas)
          ListTile(
            leading: const Icon(Icons.layers),
            title: Text(planta.identificador),
            subtitle: Text('Nivel ${planta.nivel}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: _ocupado
                      ? null
                      : () => _abrirDialogoPlanta(planta),
                  icon: const Icon(Icons.edit),
                  tooltip: 'Modificar',
                ),
                IconButton(
                  onPressed: _ocupado ? null : () => _eliminarPlanta(planta),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Eliminar',
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _listaTarifas() {
    return _bloque<Tarifa>(
      futuro: _tarifas,
      reintentar: _recargarTarifas,
      vacio:
          'Este aparcamiento todavía no tiene tarifas. Sin tarifa vigente, '
          'al crear un contrato hay que indicar el precio a mano.',
      filas: (tarifas) {
        // Vienen por tipo y de la más reciente a la más antigua: la vigente de
        // cada tipo es la primera que ya ha entrado en vigor
        final vigentes = <String, int>{};
        for (final tarifa in tarifas) {
          if (!_esFutura(tarifa.vigenteDesde)) {
            vigentes.putIfAbsent(tarifa.tipoVehiculo, () => tarifa.id);
          }
        }

        return [
          for (final tarifa in tarifas)
            _filaTarifa(
              tarifa,
              vigente: vigentes[tarifa.tipoVehiculo] == tarifa.id,
            ),
        ];
      },
    );
  }

  Widget _filaTarifa(Tarifa tarifa, {required bool vigente}) {
    final (texto, color) = vigente
        ? ('Vigente', ColoresGiapp.azulHondo)
        : _esFutura(tarifa.vigenteDesde)
        ? ('Programada', ColoresGiapp.aviso)
        : ('Anterior', ColoresGiapp.gris);

    return ListTile(
      leading: Icon(
        tarifa.tipoVehiculo == 'COCHE'
            ? Icons.directions_car
            : Icons.two_wheeler,
      ),
      // Precio y fecha en dos líneas: en una no cabían a 360 px, al lado de
      // la etiqueta
      isThreeLine: true,
      title: Text(_textoTipo(tarifa.tipoVehiculo)),
      subtitle: Text(
        '${formatearImporte(tarifa.precioMensual)} al mes\n'
        'Desde el ${formatearFecha(tarifa.vigenteDesde)}',
      ),
      trailing: EtiquetaEstado(texto: texto, color: color),
    );
  }

  Widget _listaPromociones() {
    return _bloque<Promocion>(
      futuro: _promociones,
      reintentar: _recargarPromociones,
      vacio: 'Este aparcamiento todavía no tiene promociones.',
      filas: (promociones) => [
        for (final promocion in promociones) _filaPromocion(promocion),
      ],
    );
  }

  Widget _filaPromocion(Promocion promocion) {
    final (texto, color) = !promocion.activa
        ? ('Inactiva', ColoresGiapp.gris)
        : promocion.caducada
        ? ('Caducada', ColoresGiapp.mal)
        : ('Activa', ColoresGiapp.azulHondo);

    return ListTile(
      // Pulsar la fila abre la modificación
      onTap: _ocupado ? null : () => _abrirDialogoPromocion(promocion),
      leading: const Icon(Icons.local_offer_outlined),
      title: Text('${promocion.codigo} · ${promocion.porcentajeDescuento} %'),
      subtitle: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('Caduca el ${formatearFecha(promocion.fechaCaducidad)}'),
          EtiquetaEstado(texto: texto, color: color),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Switch(
            value: promocion.activa,
            onChanged: _ocupado
                ? null
                : (activa) => _cambiarActiva(promocion, activa),
          ),
          IconButton(
            onPressed: _ocupado ? null : () => _eliminarPromocion(promocion),
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Eliminar',
          ),
        ],
      ),
    );
  }

  bool _esFutura(DateTime fecha) {
    final ahora = DateTime.now();
    return fecha.isAfter(DateTime(ahora.year, ahora.month, ahora.day));
  }

  String _textoTipo(String tipoVehiculo) {
    return tipoVehiculo == 'COCHE' ? 'Coche' : 'Moto';
  }
}

// Alta o modificación de una planta (RF-12). Devuelve la planta guardada, o
// null si se cancela.
class _DialogoPlanta extends StatefulWidget {
  final int aparcamientoId;
  final Planta? planta;

  const _DialogoPlanta({required this.aparcamientoId, required this.planta});

  @override
  State<_DialogoPlanta> createState() => _DialogoPlantaState();
}

class _DialogoPlantaState extends State<_DialogoPlanta> with EnvioFormulario {
  late final _identificador = TextEditingController(
    text: widget.planta?.identificador,
  );
  late final _nivel = TextEditingController(
    text: widget.planta?.nivel.toString(),
  );

  @override
  Set<String> get camposDelFormulario => {'identificador', 'nivel'};

  void _guardar() {
    final planta = widget.planta;
    final identificador = _identificador.text.trim();

    enviar(() {
      // Solo se llega aquí si el formulario es válido
      final nivel = int.parse(_nivel.text.trim());

      return planta == null
          ? api.crearPlanta(
              aparcamientoId: widget.aparcamientoId,
              identificador: identificador,
              nivel: nivel,
            )
          : api.actualizarPlanta(
              planta.id,
              aparcamientoId: widget.aparcamientoId,
              identificador: identificador,
              nivel: nivel,
            );
    });
  }

  @override
  void dispose() {
    _identificador.dispose();
    _nivel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return dialogoFormulario(
      titulo: widget.planta == null ? 'Nueva planta' : 'Modificar planta',
      alGuardar: _guardar,
      campos: [
        // Mismas reglas que PlantaPeticion
        CampoTexto(
          controlador: _identificador,
          etiqueta: 'Identificador',
          ayuda: 'Por ejemplo, «Sótano 1» o «Planta baja»',
          longitudMaxima: 20,
          validar: (texto) => validarObligatorio(
            texto,
            'El identificador de la planta es obligatorio',
          ),
          errorServidor: erroresServidor['identificador'],
          alCambiar: () => olvidarErrorServidor('identificador'),
        ),
        CampoTexto(
          controlador: _nivel,
          etiqueta: 'Nivel',
          ayuda:
              'Ordena las plantas: -1 para el primer sótano, 0 para la '
              'planta baja',
          teclado: const TextInputType.numberWithOptions(signed: true),
          validar: (texto) => validarEntero(
            texto,
            obligatorio: 'Hay que indicar el nivel de la planta',
          ),
          errorServidor: erroresServidor['nivel'],
          alCambiar: () => olvidarErrorServidor('nivel'),
          alEnviar: _guardar,
        ),
      ],
    );
  }
}

// Alta de una tarifa (RF-17). Las tarifas no se modifican: un precio nuevo es
// una tarifa nueva con su fecha de entrada en vigor. Devuelve la tarifa
// creada, o null si se cancela.
class _DialogoTarifa extends StatefulWidget {
  final int aparcamientoId;

  const _DialogoTarifa({required this.aparcamientoId});

  @override
  State<_DialogoTarifa> createState() => _DialogoTarifaState();
}

class _DialogoTarifaState extends State<_DialogoTarifa> with EnvioFormulario {
  final _precio = TextEditingController();
  String _tipo = 'COCHE';
  DateTime _vigenteDesde = DateTime.now();

  @override
  Set<String> get camposDelFormulario => {'precioMensual'};

  void _guardar() {
    enviar(
      () => api.crearTarifa(
        aparcamientoId: widget.aparcamientoId,
        tipoVehiculo: _tipo,
        // Solo se llega aquí si el formulario es válido
        precioMensual: leerPrecio(_precio.text),
        vigenteDesde: _vigenteDesde,
      ),
    );
  }

  @override
  void dispose() {
    _precio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return dialogoFormulario(
      titulo: 'Nueva tarifa',
      alGuardar: _guardar,
      campos: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'COCHE',
                label: Text('Coche'),
                icon: Icon(Icons.directions_car),
              ),
              ButtonSegment(
                value: 'MOTO',
                label: Text('Moto'),
                icon: Icon(Icons.two_wheeler),
              ),
            ],
            selected: {_tipo},
            onSelectionChanged: (seleccion) =>
                setState(() => _tipo = seleccion.first),
          ),
        ),
        // Mismas reglas que TarifaPeticion
        CampoTexto(
          controlador: _precio,
          etiqueta: 'Precio mensual en €',
          teclado: const TextInputType.numberWithOptions(decimal: true),
          validar: (texto) => validarPrecio(
            texto,
            obligatorio: 'El precio mensual es obligatorio',
          ),
          errorServidor: erroresServidor['precioMensual'],
          alCambiar: () => olvidarErrorServidor('precioMensual'),
        ),
        CampoFecha(
          etiqueta: 'Vigente desde',
          ayuda:
              'Los contratos nuevos toman la tarifa vigente en su fecha de '
              'entrada. Los que ya existen conservan su precio.',
          valor: _vigenteDesde,
          alCambiar: (fecha) => setState(() => _vigenteDesde = fecha),
        ),
      ],
    );
  }
}

// Alta o modificación de una promoción (RF-18). Devuelve la promoción
// guardada, o null si se cancela.
class _DialogoPromocion extends StatefulWidget {
  final int aparcamientoId;
  final Promocion? promocion;

  const _DialogoPromocion({
    required this.aparcamientoId,
    required this.promocion,
  });

  @override
  State<_DialogoPromocion> createState() => _DialogoPromocionState();
}

class _DialogoPromocionState extends State<_DialogoPromocion>
    with EnvioFormulario {
  late final _codigo = TextEditingController(text: widget.promocion?.codigo);
  late final _porcentaje = TextEditingController(
    text: widget.promocion?.porcentajeDescuento.toString(),
  );

  // Por defecto, hasta final de mes
  late DateTime _caducidad =
      widget.promocion?.fechaCaducidad ??
      DateTime(DateTime.now().year, DateTime.now().month + 1, 0);

  @override
  Set<String> get camposDelFormulario => {
    'codigo',
    'porcentajeDescuento',
    'fechaCaducidad',
  };

  void _guardar() {
    final promocion = widget.promocion;

    // Como @FutureOrPresent de PromocionPeticion: no puede nacer caducada. Al
    // modificar una promoción ya caducada, hay que darle una fecha nueva.
    final ahora = DateTime.now();
    if (_caducidad.isBefore(DateTime(ahora.year, ahora.month, ahora.day))) {
      setState(() {
        erroresServidor = {
          'fechaCaducidad': 'La fecha de caducidad no puede ser anterior a hoy',
        };
      });
      return;
    }

    enviar(() {
      // Solo se llega aquí si el formulario es válido
      final datos = DatosPromocion(
        aparcamientoId: widget.aparcamientoId,
        codigo: _codigo.text.trim(),
        porcentajeDescuento: int.parse(_porcentaje.text.trim()),
        fechaCaducidad: _caducidad,
      );

      return promocion == null
          ? api.crearPromocion(datos)
          : api.actualizarPromocion(promocion.id, datos);
    });
  }

  @override
  void dispose() {
    _codigo.dispose();
    _porcentaje.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return dialogoFormulario(
      titulo: widget.promocion == null
          ? 'Nueva promoción'
          : 'Modificar la promoción ${widget.promocion!.codigo}',
      alGuardar: _guardar,
      campos: [
        // Mismas reglas que PromocionPeticion
        CampoTexto(
          controlador: _codigo,
          etiqueta: 'Código',
          ayuda:
              'Se guarda en mayúsculas. Es el que se indica al crear el '
              'contrato',
          longitudMaxima: 20,
          validar: (texto) => validarObligatorio(
            texto,
            'El código de la promoción es obligatorio',
          ),
          errorServidor: erroresServidor['codigo'],
          alCambiar: () => olvidarErrorServidor('codigo'),
        ),
        CampoTexto(
          controlador: _porcentaje,
          etiqueta: 'Descuento en %',
          teclado: TextInputType.number,
          validar: (texto) => validarEntero(
            texto,
            obligatorio: 'El porcentaje de descuento es obligatorio',
            min: 1,
            max: 100,
            mensajeMin: 'El descuento mínimo es del 1 %',
            mensajeMax: 'El descuento máximo es del 100 %',
          ),
          errorServidor: erroresServidor['porcentajeDescuento'],
          alCambiar: () => olvidarErrorServidor('porcentajeDescuento'),
        ),
        CampoFecha(
          etiqueta: 'Caduca el',
          ayuda: 'Se puede aplicar a contratos que empiecen ese día o antes',
          valor: _caducidad,
          primeraFecha: DateTime.now(),
          errorServidor: erroresServidor['fechaCaducidad'],
          alCambiar: (fecha) {
            olvidarErrorServidor('fechaCaducidad');
            setState(() => _caducidad = fecha);
          },
        ),
      ],
    );
  }
}
