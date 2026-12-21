import 'package:flutter/material.dart';

import '../servicios/api_excepcion.dart';
import '../servicios/api_servicio.dart';
import 'comunes/formularios.dart';
import 'comunes/mensajes.dart';

// Registro público de clientes (RF-54). Al terminar, vuelve al login
// devolviendo el email para dejarlo ya escrito.
class PantallaRegistro extends StatefulWidget {
  const PantallaRegistro({super.key});

  @override
  State<PantallaRegistro> createState() => _PantallaRegistroState();
}

class _PantallaRegistroState extends State<PantallaRegistro> {
  final _formulario = GlobalKey<FormState>();

  final _nombre = TextEditingController();
  final _apellidos = TextEditingController();
  final _email = TextEditingController();
  final _telefono = TextEditingController();
  final _password = TextEditingController();
  final _repetirPassword = TextEditingController();

  bool _enviando = false;

  // Errores que devuelve el servidor, por campo. Se muestran en el campo y se
  // borran en cuanto el usuario lo cambia.
  Map<String, String> _erroresServidor = {};

  Future<void> _registrar() async {
    // Intro en el último campo también llega aquí, con el botón desactivado
    if (_enviando) return;

    setState(() => _erroresServidor = {});

    if (!_formulario.currentState!.validate()) return;

    setState(() => _enviando = true);

    final email = _email.text.trim();
    final telefono = _telefono.text.trim();

    try {
      await api.registrar(
        nombre: _nombre.text.trim(),
        apellidos: _apellidos.text.trim(),
        email: email,
        password: _password.text,
        telefono: telefono.isEmpty ? null : telefono,
      );

      if (!mounted) return;
      Navigator.of(context).pop(email);
    } on ApiExcepcion catch (e) {
      if (!mounted) return;

      if (e.estado == 409) {
        // Email repetido: el mensaje va bajo el email
        setState(() => _erroresServidor = {'email': e.mensaje});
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
    _repetirPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      // Arriba, como los demás formularios: centrado dejaba un hueco encima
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
                  CampoTexto(
                    controlador: _password,
                    etiqueta: 'Contraseña',
                    oculto: true,
                    validar: validarPassword,
                    errorServidor: _erroresServidor['password'],
                    alCambiar: () => _olvidarErrorServidor('password'),
                  ),
                  CampoTexto(
                    controlador: _repetirPassword,
                    etiqueta: 'Repetir contraseña',
                    oculto: true,
                    validar: (texto) => texto != _password.text
                        ? 'Las contraseñas no coinciden'
                        : null,
                    alEnviar: _registrar,
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _enviando ? null : _registrar,
                    child: _enviando
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Crear cuenta'),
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
