import 'package:flutter/material.dart';

import '../modelos/aparcamiento.dart';
import '../servicios/api_excepcion.dart';
import '../servicios/api_servicio.dart';
import 'comunes/formularios.dart';
import 'comunes/mensajes.dart';

// Alta por el gestor de un cliente sin cuenta (RF-01). La cuenta queda
// vinculada al aparcamiento elegido. Devuelve el cliente creado.
class PantallaAltaCliente extends StatefulWidget {
  final Aparcamiento aparcamiento;

  const PantallaAltaCliente({super.key, required this.aparcamiento});

  @override
  State<PantallaAltaCliente> createState() => _PantallaAltaClienteState();
}

class _PantallaAltaClienteState extends State<PantallaAltaCliente> {
  final _formulario = GlobalKey<FormState>();

  final _nombre = TextEditingController();
  final _apellidos = TextEditingController();
  final _email = TextEditingController();
  final _telefono = TextEditingController();
  final _password = TextEditingController();

  bool _enviando = false;
  Map<String, String> _erroresServidor = {};

  Future<void> _darDeAlta() async {
    // Intro en el último campo también llega aquí, con el botón desactivado
    if (_enviando) return;

    setState(() => _erroresServidor = {});

    if (!_formulario.currentState!.validate()) return;

    setState(() => _enviando = true);

    final telefono = _telefono.text.trim();

    try {
      final cliente = await api.altaCliente(
        nombre: _nombre.text.trim(),
        apellidos: _apellidos.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
        telefono: telefono.isEmpty ? null : telefono,
        aparcamientoId: widget.aparcamiento.id,
      );

      if (!mounted) return;
      Navigator.of(context).pop(cliente);
    } on ApiExcepcion catch (e) {
      if (!mounted) return;

      if (e.estado == 409) {
        // Ya hay una cuenta con ese email: entonces hay que vincularla
        setState(
          () => _erroresServidor = {
            'email': '${e.mensaje}. Si ya tiene cuenta, vincúlalo en su lugar',
          },
        );
      } else if (e.errores.isNotEmpty) {
        setState(() => _erroresServidor = erroresPorCampo(e));
      } else {
        mostrarError(context, e);
      }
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
    _nombre.dispose();
    _apellidos.dispose();
    _email.dispose();
    _telefono.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo cliente')),
      // Arriba, como el alta de contrato: centrado dejaba un hueco encima
      body: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formulario,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Text(
                      'Quedará como cliente de ${widget.aparcamiento.nombre}',
                    ),
                  ),
                  // Mismas reglas que ClienteAltaPeticion
                  CampoTexto(
                    controlador: _nombre,
                    etiqueta: 'Nombre',
                    longitudMaxima: 100,
                    validar: (texto) =>
                        validarObligatorio(texto, 'El nombre es obligatorio'),
                    errorServidor: _erroresServidor['nombre'],
                    alCambiar: () => _olvidarErrorServidor('nombre'),
                  ),
                  CampoTexto(
                    controlador: _apellidos,
                    etiqueta: 'Apellidos',
                    longitudMaxima: 100,
                    validar: (texto) => validarObligatorio(
                      texto,
                      'Los apellidos son obligatorios',
                    ),
                    errorServidor: _erroresServidor['apellidos'],
                    alCambiar: () => _olvidarErrorServidor('apellidos'),
                  ),
                  CampoTexto(
                    controlador: _email,
                    etiqueta: 'Email',
                    longitudMaxima: 150,
                    teclado: TextInputType.emailAddress,
                    validar: validarEmail,
                    errorServidor: _erroresServidor['email'],
                    alCambiar: () => _olvidarErrorServidor('email'),
                  ),
                  CampoTexto(
                    controlador: _telefono,
                    etiqueta: 'Teléfono (opcional)',
                    longitudMaxima: 20,
                    teclado: TextInputType.phone,
                    errorServidor: _erroresServidor['telefono'],
                    alCambiar: () => _olvidarErrorServidor('telefono'),
                  ),
                  // El gestor se la comunica al cliente, que puede cambiarla
                  // después desde su perfil
                  CampoTexto(
                    controlador: _password,
                    etiqueta: 'Contraseña inicial',
                    oculto: true,
                    validar: validarPassword,
                    errorServidor: _erroresServidor['password'],
                    alCambiar: () => _olvidarErrorServidor('password'),
                    alEnviar: _darDeAlta,
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _enviando ? null : _darDeAlta,
                    child: _enviando
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Dar de alta'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
