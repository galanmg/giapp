import 'dart:async';

import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../modelos/usuario.dart';
import '../servicios/api_servicio.dart';
import 'comunes/formularios.dart';
import 'comunes/mensajes.dart';
import 'comunes/vista_error.dart';
import 'pantalla_alta_cliente.dart';
import 'pantalla_detalle_cliente.dart';

// Sección Clientes del inicio del gestor: los clientes del aparcamiento
// elegido (RF-06), el alta de uno nuevo (RF-01) y la vinculación de uno que
// ya tiene cuenta (RF-55).
class PantallaClientes extends StatefulWidget {
  // El aparcamiento con el que trabaja, que le pasa el inicio del gestor
  final Aparcamiento aparcamiento;

  const PantallaClientes({super.key, required this.aparcamiento});

  @override
  State<PantallaClientes> createState() => _PantallaClientesState();
}

class _PantallaClientesState extends State<PantallaClientes> {
  final _buscador = TextEditingController();
  Timer? _esperaBuscador;

  late Future<List<Usuario>> _clientes = _cargar();

  Future<List<Usuario>> _cargar() {
    return api.obtenerClientes(
      aparcamientoId: widget.aparcamiento.id,
      texto: _buscador.text,
    );
  }

  Future<void> _recargar() async {
    final nuevos = _cargar();
    setState(() {
      _clientes = nuevos;
    });
    await nuevos.then((_) {}, onError: (_) {});
  }

  // Se pregunta al servidor 400 ms después de la última tecla, no en cada una
  void _alEscribir(String _) {
    _esperaBuscador?.cancel();
    _esperaBuscador = Timer(const Duration(milliseconds: 400), _recargar);
  }

  Future<void> _elegirOpcion() async {
    final opcion = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (contexto) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_add_alt_1),
              title: const Text('Dar de alta un cliente nuevo'),
              subtitle: const Text('No tiene cuenta en GIAPP'),
              onTap: () => Navigator.of(contexto).pop('alta'),
            ),
            ListTile(
              leading: const Icon(Icons.link),
              title: const Text('Vincular un cliente existente'),
              subtitle: const Text('Ya tiene cuenta: se busca por su email'),
              onTap: () => Navigator.of(contexto).pop('vincular'),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return;
    if (opcion == 'alta') await _altaCliente();
    if (opcion == 'vincular') await _vincularCliente();
  }

  Future<void> _altaCliente() async {
    final cliente = await Navigator.of(context).push<Usuario>(
      MaterialPageRoute(
        builder: (_) => PantallaAltaCliente(aparcamiento: widget.aparcamiento),
      ),
    );

    if (cliente == null || !mounted) return;
    _recargar();
    mostrarAviso(context, '${cliente.nombreCompleto} dado de alta');
  }

  Future<void> _vincularCliente() async {
    final cliente = await showDialog<ClienteEncontrado>(
      context: context,
      builder: (_) => _DialogoVincular(aparcamiento: widget.aparcamiento),
    );

    if (cliente == null || !mounted) return;
    _recargar();
    mostrarAviso(
      context,
      '${cliente.nombreCompleto} vinculado a ${widget.aparcamiento.nombre}',
    );
  }

  Future<void> _abrirCliente(Usuario cliente) async {
    final dadoDeBaja = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PantallaDetalleCliente(
          cliente: cliente,
          aparcamiento: widget.aparcamiento,
        ),
      ),
    );

    if (dadoDeBaja != true || !mounted) return;
    _recargar();
    mostrarAviso(
      context,
      '${cliente.nombreCompleto} dado de baja de este aparcamiento',
    );
  }

  @override
  void dispose() {
    _esperaBuscador?.cancel();
    _buscador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold propio solo para el botón flotante; la barra superior es la
    // del inicio del gestor
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _elegirOpcion,
        icon: const Icon(Icons.person_add),
        label: const Text('Cliente'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _buscador,
              onChanged: _alEscribir,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, apellidos o email',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: IconButton(
                  onPressed: _recargar,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Recargar',
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Usuario>>(
              future: _clientes,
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

                final clientes = snapshot.data ?? [];

                return RefreshIndicator(
                  onRefresh: _recargar,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    // Hueco abajo para que el botón flotante no tape el último
                    padding: const EdgeInsets.only(bottom: 88),
                    children: [
                      if (clientes.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            _buscador.text.trim().isEmpty
                                ? 'Este aparcamiento todavía no tiene clientes'
                                : 'Ningún cliente coincide con la búsqueda',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      for (final cliente in clientes)
                        ListTile(
                          onTap: () => _abrirCliente(cliente),
                          leading: CircleAvatar(
                            child: Text(cliente.nombre.characters.first),
                          ),
                          title: Text(cliente.nombreCompleto),
                          subtitle: Text(
                            [
                              cliente.email,
                              if (cliente.telefono != null) cliente.telefono!,
                            ].join(' · '),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                        ),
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
}

// Vincular un cliente que ya tiene cuenta (RF-55): se busca por su email
// exacto, se muestra quién es para confirmar y se vincula al aparcamiento
// elegido. Devuelve el cliente vinculado.
class _DialogoVincular extends StatefulWidget {
  final Aparcamiento aparcamiento;

  const _DialogoVincular({required this.aparcamiento});

  @override
  State<_DialogoVincular> createState() => _DialogoVincularState();
}

class _DialogoVincularState extends State<_DialogoVincular> {
  final _formulario = GlobalKey<FormState>();
  final _email = TextEditingController();

  bool _ocupado = false;
  ClienteEncontrado? _encontrado;
  String? _error;

  Future<void> _buscar() async {
    // Intro en el campo del email también llega aquí
    if (_ocupado) return;

    setState(() {
      _encontrado = null;
      _error = null;
    });

    if (!_formulario.currentState!.validate()) return;

    setState(() => _ocupado = true);

    try {
      final cliente = await api.buscarClientePorEmail(_email.text);
      if (mounted) setState(() => _encontrado = cliente);
    } catch (e) {
      // 404: no hay ningún cliente con ese email
      if (mounted) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _vincular() async {
    final cliente = _encontrado!;

    setState(() {
      _ocupado = true;
      _error = null;
    });

    try {
      await api.vincularCliente(
        aparcamientoId: widget.aparcamiento.id,
        clienteId: cliente.id,
      );
      if (!mounted) return;
      Navigator.of(context).pop(cliente);
    } catch (e) {
      // 409: ya es cliente de este aparcamiento
      if (mounted) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final encontrado = _encontrado;

    return AlertDialog(
      title: const Text('Vincular un cliente existente'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Form(
          key: _formulario,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              CampoTexto(
                controlador: _email,
                etiqueta: 'Email exacto del cliente',
                teclado: TextInputType.emailAddress,
                validar: validarEmail,
                // Si cambia el email, lo encontrado ya no vale
                alCambiar: () {
                  if (_encontrado != null || _error != null) {
                    setState(() {
                      _encontrado = null;
                      _error = null;
                    });
                  }
                },
                alEnviar: _buscar,
              ),
              if (encontrado != null)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.person),
                    title: Text(encontrado.nombreCompleto),
                    // La búsqueda no devuelve el email: es el que ha escrito el gestor
                    subtitle: Text(_email.text.trim()),
                  ),
                ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _ocupado ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        if (encontrado == null)
          FilledButton(
            onPressed: _ocupado ? null : _buscar,
            child: const Text('Buscar'),
          )
        else
          FilledButton(
            onPressed: _ocupado ? null : _vincular,
            child: Text('Vincular a ${widget.aparcamiento.nombre}'),
          ),
      ],
    );
  }
}
