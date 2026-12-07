import 'package:flutter/material.dart';

import '../../modelos/aparcamiento.dart';
import '../../servicios/api_servicio.dart';
import 'envio_formulario.dart';
import 'formularios.dart';

// Alta (RF-10) o modificación (RF-11) de un aparcamiento. Devuelve el
// aparcamiento guardado, o null si se cancela.
Future<Aparcamiento?> mostrarDialogoAparcamiento(
  BuildContext context, {
  Aparcamiento? aparcamiento,
}) {
  return showDialog<Aparcamiento>(
    context: context,
    builder: (_) => _DialogoAparcamiento(aparcamiento: aparcamiento),
  );
}

class _DialogoAparcamiento extends StatefulWidget {
  final Aparcamiento? aparcamiento;

  const _DialogoAparcamiento({required this.aparcamiento});

  @override
  State<_DialogoAparcamiento> createState() => _DialogoAparcamientoState();
}

class _DialogoAparcamientoState extends State<_DialogoAparcamiento>
    with EnvioFormulario {
  late final _nombre = TextEditingController(text: widget.aparcamiento?.nombre);
  late final _direccion = TextEditingController(
    text: widget.aparcamiento?.direccion,
  );
  late final _ciudad = TextEditingController(text: widget.aparcamiento?.ciudad);

  @override
  Set<String> get camposDelFormulario => {'nombre', 'direccion', 'ciudad'};

  void _guardar() {
    final datos = DatosAparcamiento(
      nombre: _nombre.text.trim(),
      direccion: _direccion.text.trim(),
      ciudad: _ciudad.text.trim(),
    );
    final aparcamiento = widget.aparcamiento;

    enviar(
      () => aparcamiento == null
          ? api.crearAparcamiento(datos)
          : api.actualizarAparcamiento(aparcamiento.id, datos),
    );
  }

  @override
  void dispose() {
    _nombre.dispose();
    _direccion.dispose();
    _ciudad.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return dialogoFormulario(
      titulo: widget.aparcamiento == null
          ? 'Nuevo aparcamiento'
          : 'Modificar aparcamiento',
      alGuardar: _guardar,
      campos: [
        // Mismas reglas que AparcamientoPeticion
        CampoTexto(
          controlador: _nombre,
          etiqueta: 'Nombre',
          longitudMaxima: 100,
          validar: (texto) =>
              validarObligatorio(texto, 'El nombre es obligatorio'),
          errorServidor: erroresServidor['nombre'],
          alCambiar: () => olvidarErrorServidor('nombre'),
        ),
        CampoTexto(
          controlador: _direccion,
          etiqueta: 'Dirección',
          longitudMaxima: 200,
          validar: (texto) =>
              validarObligatorio(texto, 'La dirección es obligatoria'),
          errorServidor: erroresServidor['direccion'],
          alCambiar: () => olvidarErrorServidor('direccion'),
        ),
        CampoTexto(
          controlador: _ciudad,
          etiqueta: 'Ciudad',
          longitudMaxima: 100,
          validar: (texto) =>
              validarObligatorio(texto, 'La ciudad es obligatoria'),
          errorServidor: erroresServidor['ciudad'],
          alCambiar: () => olvidarErrorServidor('ciudad'),
          alEnviar: _guardar,
        ),
      ],
    );
  }
}
