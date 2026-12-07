import 'package:flutter/material.dart';

import '../../servicios/api_excepcion.dart';
import 'formularios.dart';
import 'mensajes.dart';

// Lo que comparten los diálogos de alta y modificación: validar, enviar sin
// permitir un segundo envío mientras se espera, y mostrar los errores del
// servidor en su campo o, si no tienen campo (un 409), dentro del diálogo.
// Si el envío sale bien, el diálogo se cierra devolviendo lo guardado.
mixin EnvioFormulario<W extends StatefulWidget> on State<W> {
  final formulario = GlobalKey<FormState>();
  bool enviando = false;
  Map<String, String> erroresServidor = {};
  String? errorGeneral;

  // Los campos que muestra el formulario. Un error de validación del servidor
  // en otro campo (por ejemplo, el id de la planta) se muestra como general.
  Set<String> get camposDelFormulario;

  Future<void> enviar<T>(Future<T> Function() guardar) async {
    if (enviando) return;

    setState(() {
      erroresServidor = {};
      errorGeneral = null;
    });

    if (!formulario.currentState!.validate()) return;

    setState(() => enviando = true);

    try {
      final guardado = await guardar();
      if (!mounted) return;
      Navigator.of(context).pop(guardado);
    } on ApiExcepcion catch (e) {
      if (!mounted) return;

      final porCampo = erroresPorCampo(e);
      final todosTienenCampo =
          porCampo.isNotEmpty &&
          porCampo.keys.every(camposDelFormulario.contains);

      setState(() {
        if (todosTienenCampo) {
          erroresServidor = porCampo;
        } else {
          errorGeneral = e.mensaje;
        }
      });
    } catch (e) {
      if (mounted) setState(() => errorGeneral = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => enviando = false);
    }
  }

  void olvidarErrorServidor(String campo) {
    if (erroresServidor.containsKey(campo)) {
      setState(() => erroresServidor = {...erroresServidor}..remove(campo));
    }
  }

  // El diálogo con sus campos, el error general y los botones
  Widget dialogoFormulario({
    required String titulo,
    required List<Widget> campos,
    required VoidCallback alGuardar,
    String textoGuardar = 'Guardar',
  }) {
    return AlertDialog(
      title: Text(titulo),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Form(
          key: formulario,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                ...campos,
                if (errorGeneral != null)
                  Text(
                    errorGeneral!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: enviando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: enviando ? null : alGuardar,
          child: enviando
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(textoGuardar),
        ),
      ],
    );
  }
}
