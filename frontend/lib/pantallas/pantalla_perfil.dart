import 'package:flutter/material.dart';

import '../modelos/usuario.dart';
import '../servicios/api_excepcion.dart';
import '../servicios/api_servicio.dart';
import 'comunes/formularios.dart';
import 'comunes/mensajes.dart';
import 'comunes/vista_error.dart';

// Botón «Mi perfil» de la barra superior, para los dos roles. Al volver del
// perfil llama a alVolver, para que la pantalla de inicio se repinte con el
// nombre nuevo si ha cambiado.
class BotonPerfil extends StatelessWidget {
  final VoidCallback? alVolver;

  const BotonPerfil({super.key, this.alVolver});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PantallaPerfil()),
        );
        alVolver?.call();
      },
      icon: const Icon(Icons.account_circle_outlined),
      tooltip: 'Mi perfil',
    );
  }
}

// Perfil (RF-04): los datos del usuario, que puede cambiar salvo el email y el
// rol, y el cambio de contraseña. Igual para el gestor y para el cliente.
class PantallaPerfil extends StatefulWidget {
  const PantallaPerfil({super.key});

  @override
  State<PantallaPerfil> createState() => _PantallaPerfilState();
}

class _PantallaPerfilState extends State<PantallaPerfil> {
  late Future<Usuario> _perfil = api.obtenerPerfil();

  void _recargar() {
    setState(() {
      _perfil = api.obtenerPerfil();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: _contenido(),
    );
  }

  Widget _contenido() {
    return FutureBuilder<Usuario>(
      future: _perfil,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return VistaError(error: snapshot.error, alReintentar: _recargar);
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _FormularioDatos(usuario: snapshot.data!),
                const SizedBox(height: 16),
                const _FormularioContrasena(),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Nombre, apellidos y teléfono. Email y rol se muestran, pero no se editan.
class _FormularioDatos extends StatefulWidget {
  final Usuario usuario;

  const _FormularioDatos({required this.usuario});

  @override
  State<_FormularioDatos> createState() => _FormularioDatosState();
}

class _FormularioDatosState extends State<_FormularioDatos> {
  final _formulario = GlobalKey<FormState>();

  late final _nombre = TextEditingController(text: widget.usuario.nombre);
  late final _apellidos = TextEditingController(text: widget.usuario.apellidos);
  late final _telefono = TextEditingController(text: widget.usuario.telefono);

  bool _enviando = false;
  Map<String, String> _erroresServidor = {};

  Future<void> _guardar() async {
    if (_enviando) return;

    setState(() => _erroresServidor = {});

    if (!_formulario.currentState!.validate()) return;

    setState(() => _enviando = true);

    final telefono = _telefono.text.trim();

    try {
      await api.actualizarPerfil(
        nombre: _nombre.text.trim(),
        apellidos: _apellidos.text.trim(),
        telefono: telefono.isEmpty ? null : telefono,
      );

      if (!mounted) return;
      mostrarAviso(context, 'Datos guardados');
    } on ApiExcepcion catch (e) {
      if (!mounted) return;

      if (e.errores.isNotEmpty) {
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
    _telefono.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = widget.usuario;
    final textos = Theme.of(context).textTheme;
    final gris = TextStyle(color: Theme.of(context).colorScheme.outline);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formulario,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Mis datos', style: textos.titleMedium),
              const SizedBox(height: 4),
              Text(
                '${usuario.email} · '
                '${usuario.rol == 'GESTOR' ? 'Gestor' : 'Cliente'}',
                style: gris,
              ),
              const SizedBox(height: 16),
              // Mismas reglas que PerfilPeticion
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
                validar: (texto) =>
                    validarObligatorio(texto, 'Los apellidos son obligatorios'),
                errorServidor: _erroresServidor['apellidos'],
                alCambiar: () => _olvidarErrorServidor('apellidos'),
              ),
              CampoTexto(
                controlador: _telefono,
                etiqueta: 'Teléfono (opcional)',
                longitudMaxima: 20,
                teclado: TextInputType.phone,
                errorServidor: _erroresServidor['telefono'],
                alCambiar: () => _olvidarErrorServidor('telefono'),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _enviando ? null : _guardar,
                  child: const Text('Guardar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Cambio de contraseña: la actual, la nueva y repetirla
class _FormularioContrasena extends StatefulWidget {
  const _FormularioContrasena();

  @override
  State<_FormularioContrasena> createState() => _FormularioContrasenaState();
}

class _FormularioContrasenaState extends State<_FormularioContrasena> {
  final _formulario = GlobalKey<FormState>();

  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _repetir = TextEditingController();

  bool _enviando = false;
  Map<String, String> _erroresServidor = {};

  Future<void> _cambiar() async {
    // Intro en el último campo también llega aquí, con el botón desactivado
    if (_enviando) return;

    setState(() => _erroresServidor = {});

    if (!_formulario.currentState!.validate()) return;

    setState(() => _enviando = true);

    try {
      await api.cambiarContrasena(actual: _actual.text, nueva: _nueva.text);
      if (!mounted) return;

      _formulario.currentState!.reset();
      _actual.clear();
      _nueva.clear();
      _repetir.clear();
      mostrarAviso(context, 'Contraseña cambiada');
    } on ApiExcepcion catch (e) {
      if (!mounted) return;

      if (e.errores.isNotEmpty) {
        setState(() => _erroresServidor = erroresPorCampo(e));
      } else if (e.estado == 400) {
        // «La contraseña actual no es correcta»: llega sin campo, pero es
        // de este
        setState(() => _erroresServidor = {'contrasenaActual': e.mensaje});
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

  // Mismas reglas que CambioContrasenaPeticion
  String? _validarNueva(String? texto) {
    final obligatoria = validarObligatorio(
      texto,
      'La contraseña nueva es obligatoria',
    );
    if (obligatoria != null) return obligatoria;

    if (texto!.length < 8) {
      return 'La contraseña nueva debe tener al menos 8 caracteres';
    }

    return null;
  }

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _repetir.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formulario,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Cambiar la contraseña',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              CampoTexto(
                controlador: _actual,
                etiqueta: 'Contraseña actual',
                oculto: true,
                validar: (texto) => validarObligatorio(
                  texto,
                  'La contraseña actual es obligatoria',
                ),
                errorServidor: _erroresServidor['contrasenaActual'],
                alCambiar: () => _olvidarErrorServidor('contrasenaActual'),
              ),
              CampoTexto(
                controlador: _nueva,
                etiqueta: 'Contraseña nueva',
                oculto: true,
                validar: _validarNueva,
                errorServidor: _erroresServidor['contrasenaNueva'],
                alCambiar: () => _olvidarErrorServidor('contrasenaNueva'),
              ),
              CampoTexto(
                controlador: _repetir,
                etiqueta: 'Repetir la contraseña nueva',
                oculto: true,
                validar: (texto) => texto != _nueva.text
                    ? 'Las contraseñas no coinciden'
                    : null,
                alEnviar: _cambiar,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _enviando ? null : _cambiar,
                  child: const Text('Cambiar contraseña'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
