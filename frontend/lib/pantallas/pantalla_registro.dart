import 'package:flutter/material.dart';

import '../servicios/api_excepcion.dart';
import '../servicios/api_servicio.dart';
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
        setState(
          () => _erroresServidor = {
            for (final error in e.errores) error.campo: e.errorDe(error.campo)!,
          },
        );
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
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formulario,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _campo(
                    campo: 'nombre',
                    controlador: _nombre,
                    etiqueta: 'Nombre',
                    longitudMaxima: 100,
                    validar: (texto) =>
                        _obligatorio(texto, 'El nombre es obligatorio'),
                  ),
                  _campo(
                    campo: 'apellidos',
                    controlador: _apellidos,
                    etiqueta: 'Apellidos',
                    longitudMaxima: 100,
                    validar: (texto) =>
                        _obligatorio(texto, 'Los apellidos son obligatorios'),
                  ),
                  _campo(
                    campo: 'email',
                    controlador: _email,
                    etiqueta: 'Email',
                    longitudMaxima: 150,
                    teclado: TextInputType.emailAddress,
                    validar: _validarEmail,
                  ),
                  _campo(
                    campo: 'telefono',
                    controlador: _telefono,
                    etiqueta: 'Teléfono (opcional)',
                    longitudMaxima: 20,
                    teclado: TextInputType.phone,
                  ),
                  _campo(
                    campo: 'password',
                    controlador: _password,
                    etiqueta: 'Contraseña',
                    oculto: true,
                    validar: _validarPassword,
                  ),
                  _campo(
                    campo: 'repetirPassword',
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

  Widget _campo({
    required String campo,
    required TextEditingController controlador,
    required String etiqueta,
    int? longitudMaxima,
    TextInputType? teclado,
    bool oculto = false,
    FormFieldValidator<String>? validar,
    VoidCallback? alEnviar,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controlador,
        decoration: InputDecoration(
          labelText: etiqueta,
          border: const OutlineInputBorder(),
          // Sin el contador «0/100» debajo del campo
          counterText: '',
        ),
        maxLength: longitudMaxima,
        keyboardType: teclado,
        obscureText: oculto,
        validator: validar,
        // El error del servidor manda sobre el del validador
        forceErrorText: _erroresServidor[campo],
        onChanged: (_) => _olvidarErrorServidor(campo),
        onFieldSubmitted: alEnviar == null ? null : (_) => alEnviar(),
      ),
    );
  }

  // Mismas reglas que RegistroPeticion en el backend

  String? _obligatorio(String? texto, String mensaje) {
    return texto == null || texto.trim().isEmpty ? mensaje : null;
  }

  // Tan permisivo como el @Email del backend: algo a cada lado de una @ y sin
  // espacios. Si fuera más estricto, rechazaría emails que el servidor acepta.
  String? _validarEmail(String? texto) {
    final email = texto?.trim() ?? '';

    if (email.isEmpty) return 'El email es obligatorio';

    if (!RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch(email)) {
      return 'El email no tiene un formato válido';
    }

    return null;
  }

  String? _validarPassword(String? texto) {
    // Como @NotBlank: una contraseña de solo espacios cuenta como vacía
    if (texto == null || texto.trim().isEmpty) {
      return 'La contraseña es obligatoria';
    }

    if (texto.length < 8) {
      return 'La contraseña debe tener al menos 8 caracteres';
    }

    return null;
  }
}
