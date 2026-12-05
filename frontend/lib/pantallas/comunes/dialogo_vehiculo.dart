import 'package:flutter/material.dart';

import '../../modelos/vehiculo.dart';
import '../../servicios/api_excepcion.dart';
import 'formularios.dart';
import 'mensajes.dart';

// Diálogo para dar de alta o modificar un vehículo. No sabe a qué endpoint
// llama: lo decide quien lo abre con «guardar» (el gestor para un cliente, o
// el cliente para sí mismo). Devuelve el vehículo guardado, o null si se cancela.
Future<Vehiculo?> mostrarDialogoVehiculo(
  BuildContext context, {
  Vehiculo? vehiculo,
  required Future<Vehiculo> Function(DatosVehiculo datos) guardar,
}) {
  return showDialog<Vehiculo>(
    context: context,
    builder: (_) => _DialogoVehiculo(vehiculo: vehiculo, guardar: guardar),
  );
}

class _DialogoVehiculo extends StatefulWidget {
  final Vehiculo? vehiculo;
  final Future<Vehiculo> Function(DatosVehiculo datos) guardar;

  const _DialogoVehiculo({required this.vehiculo, required this.guardar});

  @override
  State<_DialogoVehiculo> createState() => _DialogoVehiculoState();
}

class _DialogoVehiculoState extends State<_DialogoVehiculo> {
  final _formulario = GlobalKey<FormState>();

  late final _matricula = TextEditingController(
    text: widget.vehiculo?.matricula,
  );
  late final _marca = TextEditingController(text: widget.vehiculo?.marca);
  late final _modelo = TextEditingController(text: widget.vehiculo?.modelo);
  late String _tipo = widget.vehiculo?.tipo ?? 'COCHE';

  bool _enviando = false;
  Map<String, String> _erroresServidor = {};

  // Errores sin campo, como un 409: van dentro del diálogo, no en un SnackBar
  String? _error;

  Future<void> _guardar() async {
    setState(() {
      _erroresServidor = {};
      _error = null;
    });

    if (!_formulario.currentState!.validate()) return;

    setState(() => _enviando = true);

    try {
      final guardado = await widget.guardar(
        DatosVehiculo(
          matricula: _matricula.text.trim(),
          marca: _marca.text.trim(),
          modelo: _modelo.text.trim(),
          tipo: _tipo,
        ),
      );

      if (!mounted) return;
      Navigator.of(context).pop(guardado);
    } on ApiExcepcion catch (e) {
      if (!mounted) return;

      setState(() {
        if (e.errores.isNotEmpty) {
          _erroresServidor = erroresPorCampo(e);
        } else {
          // Matrícula repetida en la cuenta, cambio de tipo con contrato activo...
          _error = e.mensaje;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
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
    _matricula.dispose();
    _marca.dispose();
    _modelo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final esNuevo = widget.vehiculo == null;

    return AlertDialog(
      title: Text(esNuevo ? 'Nuevo vehículo' : 'Modificar vehículo'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Form(
          key: _formulario,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                // Mismas reglas que VehiculoPeticion
                CampoTexto(
                  controlador: _matricula,
                  etiqueta: 'Matrícula',
                  longitudMaxima: 15,
                  validar: (texto) =>
                      validarObligatorio(texto, 'La matrícula es obligatoria'),
                  errorServidor: _erroresServidor['matricula'],
                  alCambiar: () => _olvidarErrorServidor('matricula'),
                ),
                CampoTexto(
                  controlador: _marca,
                  etiqueta: 'Marca',
                  longitudMaxima: 50,
                  validar: (texto) =>
                      validarObligatorio(texto, 'La marca es obligatoria'),
                  errorServidor: _erroresServidor['marca'],
                  alCambiar: () => _olvidarErrorServidor('marca'),
                ),
                CampoTexto(
                  controlador: _modelo,
                  etiqueta: 'Modelo',
                  longitudMaxima: 50,
                  validar: (texto) =>
                      validarObligatorio(texto, 'El modelo es obligatorio'),
                  errorServidor: _erroresServidor['modelo'],
                  alCambiar: () => _olvidarErrorServidor('modelo'),
                ),
                SegmentedButton<String>(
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
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _enviando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _enviando ? null : _guardar,
          child: _enviando
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Guardar'),
        ),
      ],
    );
  }
}
