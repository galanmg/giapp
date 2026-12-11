import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../modelos/contrato.dart';
import '../modelos/plaza.dart';
import '../modelos/usuario.dart';
import '../modelos/vehiculo.dart';
import '../servicios/api_excepcion.dart';
import '../servicios/api_servicio.dart';
import '../servicios/formato.dart';
import 'comunes/estados.dart';
import 'comunes/formularios.dart';
import 'comunes/mensajes.dart';
import 'comunes/selector_plaza.dart';
import 'comunes/vista_error.dart';

// Alta de un contrato en el aparcamiento elegido (RF-20 a RF-23). Devuelve el
// contrato creado. Las reglas de negocio (capacidad, tarifa, promoción) las
// aplica el backend: aquí solo se recogen los datos.
class PantallaNuevoContrato extends StatefulWidget {
  final Aparcamiento aparcamiento;

  const PantallaNuevoContrato({super.key, required this.aparcamiento});

  @override
  State<PantallaNuevoContrato> createState() => _PantallaNuevoContratoState();
}

class _PantallaNuevoContratoState extends State<PantallaNuevoContrato> {
  final _formulario = GlobalKey<FormState>();

  // Clientes y plazas del aparcamiento, que se cargan a la vez al entrar
  late Future<(List<Usuario>, List<Plaza>)> _datos = _cargarDatos();

  int? _clienteId;
  Future<List<(Vehiculo, String?)>>? _vehiculos;
  int? _vehiculoId;
  int? _plazaId;
  DateTime _fechaInicio = DateTime.now();
  String _periodicidad = 'MENSUAL';
  final _precio = TextEditingController();
  final _codigo = TextEditingController();

  bool _enviando = false;
  Map<String, String> _erroresServidor = {};

  Future<(List<Usuario>, List<Plaza>)> _cargarDatos() async {
    final aparcamientoId = widget.aparcamiento.id;

    final (clientes, plazas) = await (
      api.obtenerClientes(aparcamientoId: aparcamientoId),
      api.obtenerPlazas(aparcamientoId: aparcamientoId),
    ).wait;

    return (clientes, plazas);
  }

  void _recargarDatos() {
    setState(() {
      _datos = _cargarDatos();
    });
  }

  // Al elegir cliente se cargan sus vehículos y se olvida el vehículo anterior
  void _elegirCliente(int? clienteId) {
    setState(() {
      _clienteId = clienteId;
      _vehiculoId = null;
      _vehiculos = clienteId == null ? null : _cargarVehiculos(clienteId);
    });
  }

  // Sus vehículos, cada uno con la plaza de este aparcamiento que ya ocupa (o null).
  // Uno que ya tiene contrato activo no se puede elegir: el backend daría 409. Los
  // contratos en aparcamientos de otros gestores no se ven aquí; ahí avisa el 409.
  Future<List<(Vehiculo, String?)>> _cargarVehiculos(int clienteId) async {
    final (vehiculos, contratos) = await (
      api.obtenerVehiculosDeCliente(clienteId),
      api.obtenerContratos(
        aparcamientoId: widget.aparcamiento.id,
        clienteId: clienteId,
        estado: 'ACTIVO',
      ),
    ).wait;

    // El contrato identifica el vehículo por su matrícula
    final plazaDe = {
      for (final contrato in contratos) contrato.vehiculo: contrato.plaza,
    };

    return [
      for (final vehiculo in vehiculos) (vehiculo, plazaDe[vehiculo.matricula]),
    ];
  }

  Future<void> _elegirFecha() async {
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fechaInicio,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035, 12, 31),
      helpText: 'Fecha de entrada',
    );

    if (elegida != null) setState(() => _fechaInicio = elegida);
  }

  Future<void> _crear() async {
    setState(() => _erroresServidor = {});

    if (!_formulario.currentState!.validate()) return;

    setState(() => _enviando = true);

    final precio = _precio.text.trim();
    final codigo = _codigo.text.trim();

    try {
      final contrato = await api.crearContrato(
        DatosContrato(
          fechaInicio: _fechaInicio,
          periodicidad: _periodicidad,
          precioMensual: precio.isEmpty ? null : leerPrecio(precio),
          titularId: _clienteId!,
          plazaId: _plazaId!,
          vehiculoId: _vehiculoId!,
          codigoPromocion: codigo.isEmpty ? null : codigo,
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pop(contrato);
    } on ApiExcepcion catch (e) {
      if (!mounted) return;

      if (e.errores.isNotEmpty) {
        setState(() => _erroresServidor = erroresPorCampo(e));
      } else {
        // El 409 de capacidad y los 400 de tarifa o promoción se leen enteros
        await mostrarErrorEnDialogo(
          context,
          e,
          titulo: 'No se ha podido crear el contrato',
        );
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _olvidarErrorServidor(String campo) {
    if (_erroresServidor.containsKey(campo)) {
      setState(() => _erroresServidor = {..._erroresServidor}..remove(campo));
    }
  }

  @override
  void dispose() {
    _precio.dispose();
    _codigo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo contrato')),
      body: FutureBuilder<(List<Usuario>, List<Plaza>)>(
        future: _datos,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return VistaError(
              error: snapshot.error,
              alReintentar: _recargarDatos,
            );
          }

          final (clientes, plazas) = snapshot.data!;

          if (clientes.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Este aparcamiento todavía no tiene clientes. Da de alta '
                  'o vincula uno en la sección Clientes.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return _formularioContrato(clientes, plazas);
        },
      ),
    );
  }

  Widget _formularioContrato(List<Usuario> clientes, List<Plaza> plazas) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Form(
            key: _formulario,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Cliente
                DropdownButtonFormField<int>(
                  initialValue: _clienteId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Cliente',
                    border: OutlineInputBorder(),
                  ),
                  validator: (id) =>
                      id == null ? 'Hay que indicar el titular' : null,
                  onChanged: _elegirCliente,
                  items: [
                    for (final cliente in clientes)
                      DropdownMenuItem(
                        value: cliente.id,
                        child: Text(
                          '${cliente.nombreCompleto} · ${cliente.email}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. Vehículo, de los del cliente elegido
                _selectorVehiculo(),
                const SizedBox(height: 16),

                // 3. Plaza
                SelectorPlaza(
                  plazas: plazas,
                  valor: _plazaId,
                  alCambiar: (id) => setState(() => _plazaId = id),
                ),
                const SizedBox(height: 16),

                // 4. Fecha de entrada, periodicidad, precio y promoción
                InkWell(
                  onTap: _elegirFecha,
                  borderRadius: BorderRadius.circular(4),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Fecha de entrada',
                      border: const OutlineInputBorder(),
                      suffixIcon: const Icon(Icons.calendar_today),
                      errorText: _erroresServidor['fechaInicio'],
                    ),
                    child: Text(formatearFecha(_fechaInicio)),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _periodicidad,
                  decoration: const InputDecoration(
                    labelText: 'Periodicidad de pago',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (valor) =>
                      setState(() => _periodicidad = valor ?? 'MENSUAL'),
                  items: [
                    for (final periodicidad in periodicidades)
                      DropdownMenuItem(
                        value: periodicidad,
                        child: Text(textoPeriodicidad(periodicidad)),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                CampoTexto(
                  controlador: _precio,
                  etiqueta: 'Precio mensual en € (opcional)',
                  ayuda: 'Si se deja vacío, se aplica la tarifa vigente',
                  teclado: const TextInputType.numberWithOptions(decimal: true),
                  // Opcional: sin precio, el backend aplica la tarifa vigente
                  validar: validarPrecio,
                  errorServidor: _erroresServidor['precioMensual'],
                  alCambiar: () => _olvidarErrorServidor('precioMensual'),
                ),
                CampoTexto(
                  controlador: _codigo,
                  etiqueta: 'Código de promoción (opcional)',
                  longitudMaxima: 20,
                  errorServidor: _erroresServidor['codigoPromocion'],
                  alCambiar: () => _olvidarErrorServidor('codigoPromocion'),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _enviando ? null : _crear,
                  child: _enviando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Crear contrato'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _selectorVehiculo() {
    final vehiculos = _vehiculos;

    if (vehiculos == null) {
      return const _CampoDesactivado(
        etiqueta: 'Vehículo',
        texto: 'Elige antes el cliente',
      );
    }

    return FutureBuilder<List<(Vehiculo, String?)>>(
      future: vehiculos,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _CampoDesactivado(
            etiqueta: 'Vehículo',
            texto: 'Cargando sus vehículos...',
          );
        }

        if (snapshot.hasError) {
          return _CampoDesactivado(
            etiqueta: 'Vehículo',
            texto: mensajeDeError(snapshot.error),
            alReintentar: () => _elegirCliente(_clienteId),
          );
        }

        final lista = snapshot.data ?? [];

        if (lista.isEmpty) {
          return const _CampoDesactivado(
            etiqueta: 'Vehículo',
            texto: 'Este cliente no tiene vehículos',
          );
        }

        return DropdownButtonFormField<int>(
          // La clave cambia con el cliente: el desplegable empieza de cero
          key: ValueKey(_clienteId),
          initialValue: _vehiculoId,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Vehículo',
            border: OutlineInputBorder(),
          ),
          validator: (id) => id == null ? 'Hay que indicar el vehículo' : null,
          onChanged: (id) => setState(() => _vehiculoId = id),
          items: [
            for (final (vehiculo, plaza) in lista)
              DropdownMenuItem(
                value: vehiculo.id,
                // Con contrato activo no se puede elegir, y se dice dónde está
                enabled: plaza == null,
                child: Text(
                  '${vehiculo.matricula} · ${vehiculo.marca} ${vehiculo.modelo} '
                  '(${vehiculo.esCoche ? 'coche' : 'moto'})'
                  '${plaza == null ? '' : ' · ya está en la plaza $plaza'}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        );
      },
    );
  }
}

// Campo que todavía no se puede usar, con el motivo
class _CampoDesactivado extends StatelessWidget {
  final String etiqueta;
  final String texto;

  // Si llega, un botón para volver a intentarlo (por ejemplo, tras un error)
  final VoidCallback? alReintentar;

  const _CampoDesactivado({
    required this.etiqueta,
    required this.texto,
    this.alReintentar,
  });

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: etiqueta,
        border: const OutlineInputBorder(),
        enabled: false,
        suffixIcon: alReintentar == null
            ? null
            : IconButton(
                onPressed: alReintentar,
                icon: const Icon(Icons.refresh),
                tooltip: 'Reintentar',
              ),
      ),
      child: Text(
        texto,
        style: TextStyle(color: Theme.of(context).disabledColor),
      ),
    );
  }
}
