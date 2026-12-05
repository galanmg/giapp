import 'package:flutter/material.dart';

import '../servicios/api_servicio.dart';
import 'comunes/mensajes.dart';
import 'pantalla_inicio_cliente.dart';
import 'pantalla_inicio_gestor.dart';
import 'pantalla_registro.dart';

class PantallaLogin extends StatefulWidget {
  // Mensaje que se muestra al llegar, por ejemplo cuando ha caducado la sesión
  final String? aviso;

  const PantallaLogin({super.key, this.aviso});

  @override
  State<PantallaLogin> createState() => _PantallaLoginState();
}

class _PantallaLoginState extends State<PantallaLogin> {
  final _emailControlador = TextEditingController(text: 'gestor@giapp.com');
  final _passwordControlador = TextEditingController(text: 'giapp1234');

  bool _cargando = false;
  late String? _error = widget.aviso;

  Future<void> _entrar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      await api.login(_emailControlador.text.trim(), _passwordControlador.text);

      if (!mounted) return;

      // Cada rol a su pantalla de inicio
      final Widget inicio = api.esGestor
          ? const PantallaInicioGestor()
          : const PantallaInicioCliente();

      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => inicio));
    } catch (e) {
      // El mensaje viene del servidor: credenciales incorrectas, cuenta desactivada...
      setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  // El registro devuelve el email de la cuenta nueva, o null si se vuelve atrás
  Future<void> _irARegistro() async {
    final email = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const PantallaRegistro()));

    if (email == null || !mounted) return;

    setState(() {
      _emailControlador.text = email;
      _passwordControlador.clear();
      _error = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cuenta creada. Ya puedes entrar.')),
    );
  }

  @override
  void dispose() {
    _emailControlador.dispose();
    _passwordControlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.local_parking, size: 64),
                const SizedBox(height: 8),
                Text(
                  'GIAPP',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Gestión Integral de Aparcamientos',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _emailControlador,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordControlador,
                  decoration: const InputDecoration(
                    labelText: 'Contraseña',
                    border: OutlineInputBorder(),
                  ),
                  obscureText: true,
                  onSubmitted: (_) => _entrar(),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _cargando ? null : _entrar,
                  child: _cargando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Entrar'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _cargando ? null : _irARegistro,
                  child: const Text('¿No tienes cuenta? Regístrate'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
