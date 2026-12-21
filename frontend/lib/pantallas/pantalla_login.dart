import 'package:flutter/material.dart';

import '../servicios/api_servicio.dart';
import '../tema.dart';
import 'comunes/mensajes.dart';
import 'comunes/navegacion_adaptable.dart';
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
  final _emailControlador = TextEditingController();
  final _passwordControlador = TextEditingController();

  bool _cargando = false;
  late String? _error = widget.aviso;

  Future<void> _entrar() async {
    // Intro en el campo de la contraseña también llega aquí
    if (_cargando) return;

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

    mostrarAviso(context, 'Cuenta creada. Ya puedes entrar.');
  }

  @override
  void dispose() {
    _emailControlador.dispose();
    _passwordControlador.dispose();
    super.dispose();
  }

  // Como el wireframe P01: en escritorio, el panel azul con la marca a la
  // izquierda y el formulario a la derecha; en el móvil, la marca en una
  // franja azul arriba
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, restricciones) {
          if (restricciones.maxWidth >= NavegacionAdaptable.anchoMenuLateral) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 5, child: _panelMarca()),
                Expanded(
                  flex: 6,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(40),
                      child: _formulario(),
                    ),
                  ),
                ),
              ],
            );
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: ColoresGiapp.azul,
                  padding: EdgeInsets.fromLTRB(
                    24,
                    24 + MediaQuery.paddingOf(context).top,
                    24,
                    24,
                  ),
                  child: const Align(
                    alignment: Alignment.centerLeft,
                    child: MarcaGiapp(escala: 1.2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: _formulario(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _panelMarca() {
    const tenue = TextStyle(
      color: Color(0xB8F2F4F0),
      fontSize: 15,
      height: 1.5,
    );

    return Container(
      color: ColoresGiapp.azul,
      padding: const EdgeInsets.fromLTRB(44, 48, 44, 48),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MarcaGiapp(escala: 1.35),
          SizedBox(height: 8),
          Text('Gestión integral de aparcamientos', style: tenue),
          Spacer(),
          SizedBox(
            width: 320,
            child: Text(
              'Plazas, clientes, contratos y recibos de tus aparcamientos, '
              'desde el móvil o el ordenador.',
              style: tenue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _formulario() {
    final textos = Theme.of(context).textTheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 384),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Acceso', style: textos.displaySmall),
          const SizedBox(height: 8),
          const Text(
            'Entra con tu correo y tu contraseña.',
            style: TextStyle(color: ColoresGiapp.gris, fontSize: 16),
          ),
          const SizedBox(height: 28),
          TextField(
            controller: _emailControlador,
            decoration: const InputDecoration(labelText: 'Email'),
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordControlador,
            decoration: const InputDecoration(labelText: 'Contraseña'),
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
              style: const TextStyle(color: ColoresGiapp.mal),
            ),
          ],
          const SizedBox(height: 24),
          const Divider(color: ColoresGiapp.borde, height: 1),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _cargando ? null : _irARegistro,
            child: const Text('¿No tienes cuenta? Regístrate'),
          ),
        ],
      ),
    );
  }
}
